import AVFoundation
import Combine
import SwiftUI
import UIKit

@MainActor
final class AssistantCoordinator: ObservableObject {

    private enum VisionFrame {
        static let maxEdge: CGFloat = 384
    }

    // MARK: - Published state

    @Published var mode: AssistantMode = .idle
    @Published var liveTranscript: String = ""
    @Published var liveResponseText: String = ""
    @Published var errorMessage: String?

    @Published var activeMode: AppMode = .general {
        didSet { handleModeChange(from: oldValue, to: activeMode) }
    }

    // MARK: - Services

    let cameraService     = CameraService()
    let permissionManager = PermissionManager()
    let locationService   = LocationService()
    let realtimeService   = OpenAIRealtimeService()
    let voiceCommands     = VoiceCommandService()
    let esp32Camera       = ESP32CameraService()
    private(set) lazy var ttsService = SpeechSynthesizerService()
    private let onboarding = OnboardingStore.shared

    // UI commands forwarded to the view
    @Published var uiCommand: RecognizedVoiceCommand?

    // MARK: - Private

    private var isMainViewVisible = false
    private var callbacksReady = false
    private var voiceCommandObserversReady = false
    private var pendingVoiceCommandResumeAfterLocalSpeech = false
    private var capturedFrameAtPTTStart: Data?
    private var cancellables = Set<AnyCancellable>()
    private var pttTask: Task<Void, Never>?
    private var pttProcessingTimeout: Task<Void, Never>?
    private var videoStartAnnouncementTask: Task<Void, Never>?

    // MARK: - Init

    init() {
        realtimeService.activeMode = activeMode
        observeLanguageChanges()
    }

    // MARK: - Lifecycle

    func onAppear() {
        permissionManager.checkAll()
        if !permissionManager.allGranted {
            permissionManager.requestAll()
        }
        activateAssistantIfPossible()
    }

    func onBecameActive() {
        permissionManager.checkAll()
        guard isMainViewVisible else { return }
        if activeMode == .arGlasses {
            esp32Camera.discoverHostViaBluetooth()
            esp32Camera.startPolling()
        }
        if activeMode != .arGlasses, !cameraService.isRunning { cameraService.start() }
    }

    func onResignActive() {
        ttsService.stop()
        esp32Camera.stopPolling(preserveLatestFrame: true)
        if isMainViewVisible { cameraService.stop() }
    }

    func onPermissionsGranted() {
        permissionManager.checkAll()
        guard isMainViewVisible, permissionManager.allGranted else { return }
    }

    func onMainViewAppear() {
        isMainViewVisible = true
        if !permissionManager.allGranted {
            permissionManager.requestAll()
        }
        // Camera starts first — it calls startRunning() which is a blocking hardware
        // init on first launch. VoiceCommandService (AVAudioEngine) must NOT start
        // simultaneously as it competes for audio hardware resources.
        activateAssistantIfPossible()
        if activeMode == .arGlasses {
            esp32Camera.discoverHostViaBluetooth()
            esp32Camera.startPolling()
            cameraService.stop()
        }
        observeVoiceCommands()

        // Delay voice commands and presence so camera session gets exclusive access
        // to system audio hardware during its blocking startRunning() call.
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)   // 2 s — camera startup window
            guard let self, self.isMainViewVisible else { return }
            self.voiceCommands.start()
        }
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)   // 3 s — after camera + voice ready
            guard let self, self.isMainViewVisible else { return }
            self.startPresenceAndSOS()
        }
    }

    func onMainViewDisappear() {
        isMainViewVisible = false
        ttsService.stop()
        cameraService.stop()
        esp32Camera.stopPolling(preserveLatestFrame: true)
        realtimeService.disconnect()
        voiceCommands.stop()
        SOSManager.shared.stopMonitoring()
        UserPresenceService.shared.stop()
    }

    // MARK: - PTT (Push-to-Talk)

    func startPTT() {
        pttTask?.cancel(); pttTask = nil
        pttProcessingTimeout?.cancel(); pttProcessingTimeout = nil

        mode = .recording
        if activeMode != .arGlasses {
            HapticService.shared.single()
        }
        ttsService.stop()
        voiceCommands.pause()

        let frameJPEG = currentVisionFrame(maxEdge: VisionFrame.maxEdge)
        capturedFrameAtPTTStart = frameJPEG

        realtimeService.connect()
        realtimeService.startPTT(frameJPEG: frameJPEG)
    }

    func stopPTT() {
        pttTask?.cancel(); pttTask = nil

        guard realtimeService.state == .recording else {
            mode = .idle
            capturedFrameAtPTTStart = nil
            voiceCommands.resume()
            return
        }

        mode = .processing
        let frameJPEG = currentVisionFrame(maxEdge: VisionFrame.maxEdge)
        if activeMode == .arGlasses, frameJPEG == nil {
            Task { @MainActor [weak self] in
                guard let self else { return }
                let remoteFrame = await self.esp32Camera.fetchSnapshot()
                self.finishPTTResponse(with: remoteFrame ?? self.capturedFrameAtPTTStart)
            }
            return
        }
        finishPTTResponse(with: frameJPEG ?? capturedFrameAtPTTStart)
    }

    // MARK: - Presence + SOS

    private func startPresenceAndSOS() {
        guard AppConfig.presenceMonitoringEnabled else { return }
        guard AuthServiceHolder.shared.currentRole?.isStandardUser == true else { return }
        guard let uid = AuthServiceHolder.shared.currentUID else { return }
        UserPresenceService.shared.capturePhoto = { [weak self] in
            guard let self else { return nil }
            return self.currentVisionFrame(maxEdge: 512)
        }
        UserPresenceService.shared.start(userId: uid)

        SOSManager.shared.startMonitoring()
        SOSManager.shared.onSOS = { [weak self] in
            self?.triggerSOS()
        }
    }

    func triggerSOS() {
        guard AuthServiceHolder.shared.currentRole?.isStandardUser == true else { return }
        let language: DetectedLanguage = OnboardingStore.shared.profile.language == .kazakh ? .kazakh : .russian

        HapticService.shared.sos()
        let sosPhrase  = JanarymVoice.shared.sosSent()
        let medReadout = MedCardViewModel.shared.sosReadoutText()
        let fullText   = medReadout.isEmpty ? sosPhrase : "\(sosPhrase) \(medReadout)"
        speakVoiceFeedback(fullText, language: language)

        guard let uid = AuthServiceHolder.shared.currentUID else { return }
        let loc = UserPresenceService.shared.lastLocation
        if loc == nil {
            print("AssistantCoordinator: SOS triggered without location — sending with (0, 0)")
        }
        Task {
            await FirestoreService.shared.triggerSOS(
                userId: uid,
                lat: loc?.coordinate.latitude ?? 0,
                lng: loc?.coordinate.longitude ?? 0
            )
        }
    }

    // MARK: - Mode change

    private func handleModeChange(from old: AppMode, to new: AppMode) {
        realtimeService.activeMode = new
        let kk = onboarding.profile.language == .kazakh
        let lang: DetectedLanguage = kk ? .kazakh : .russian
        switch new {
        case .navigation:
            locationService.start()
            speakVoiceFeedback(kk ? "Навигация режимі қосылды." : "Режим навигации включён.", language: lang)
        case .arGlasses:
            cameraService.stop()
            esp32Camera.discoverHostViaBluetooth()
            esp32Camera.startPolling()
            speakVoiceFeedback(kk ? "AR көзілдірік режимі. Дауыспен басқарыңыз." : "Режим AR очков. Управляйте голосом.", language: lang)
        default:
            if old == .navigation { locationService.stop() }
            if old == .arGlasses {
                esp32Camera.stopPolling(preserveLatestFrame: true)
                speakVoiceFeedback(kk ? "AR режимі өшірілді." : "Режим AR очков выключен.", language: lang)
            }
            if new != .arGlasses, isMainViewVisible, !cameraService.isRunning {
                cameraService.start()
            }
        }
    }

    // MARK: - Private helpers

    private func activateAssistantIfPossible() {
        guard isMainViewVisible else { return }

        ensureCallbacks()

        // Keep the phone camera free when AR glasses mode is active; otherwise
        // start it immediately for on-device preview and capture.
        if activeMode == .arGlasses {
            cameraService.stop()
        } else if !cameraService.isRunning {
            cameraService.start()
        }
        setupCameraCallbacks()

        guard permissionManager.allGranted else { return }
        // Delay OpenAI connection so camera gets system resources first
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard let self, self.isMainViewVisible else { return }
            self.realtimeService.connect()
            // Don't overwrite mode if PTT/processing already started within this window.
            if self.mode != .recording && self.mode != .processing && self.mode != .speaking {
                self.mode = .idle
            }
        }
    }

    private func setupCameraCallbacks() {
        cameraService.autoTorchEnabled = true
        cameraService.onTorchChanged = { [weak self] isOn in
            guard let self else { return }
            self.speakGPTFeedback(isOn ? JanarymVoice.shared.torchOn() : JanarymVoice.shared.torchOff())
        }
        cameraService.onVideoRecordingChanged = { [weak self] isRecording in
            guard let self else { return }
            if isRecording {
                self.liveResponseText = JanarymVoice.shared.videoStarted()
                HapticService.shared.single()
                self.scheduleVideoStartAnnouncement()
            } else {
                self.videoStartAnnouncementTask?.cancel()
                self.videoStartAnnouncementTask = nil
            }
        }
        cameraService.onVideoSaved = { [weak self] _ in
            guard let self else { return }
            self.videoStartAnnouncementTask?.cancel()
            self.videoStartAnnouncementTask = nil
            self.liveResponseText = JanarymVoice.shared.videoSaved()
            self.speakGPTFeedback(JanarymVoice.shared.videoSaved())
        }
        cameraService.onVideoRecordingFailed = { [weak self] message in
            guard let self else { return }
            self.videoStartAnnouncementTask?.cancel()
            self.videoStartAnnouncementTask = nil
            self.liveResponseText = message
            self.speakGPTFeedback(message)
        }
    }

    // MARK: - Voice command handler

    private func observeVoiceCommands() {
        guard !voiceCommandObserversReady else { return }
        voiceCommandObserversReady = true

        voiceCommands.$lastCommand
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] cmd in self?.handleVoiceCommand(cmd) }
            .store(in: &cancellables)

        // Pause voice commands while AI is speaking or recording
        realtimeService.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                guard let self else { return }
                switch state {
                case .recording, .processing, .speaking:
                    self.voiceCommands.pause()
                case .idle:
                    // Only resume voice commands when we're truly idle. During startPTT,
                    // state transiently hits .idle (from connect()) while mode is
                    // already .recording — resuming here would restart AVAudioEngine
                    // and kill the SFSpeechRecognizer that's about to start.
                    if self.mode != .recording && self.mode != .processing {
                        self.voiceCommands.resume()
                    }
                default:
                    break
                }
            }
            .store(in: &cancellables)
    }

    private func handleVoiceCommand(_ cmd: RecognizedVoiceCommand) {
        let lang: DetectedLanguage = onboarding.profile.language == .kazakh ? .kazakh : .russian
        let kk = lang == .kazakh

        switch cmd {
        // Torch
        case .torchOn:
            cameraService.setTorch(on: true)

        case .torchOff:
            cameraService.setTorch(on: false)

        case .torchToggle:
            let isOn = cameraService.currentBrightness < 0.5
            cameraService.setTorch(on: isOn)

        // Time
        case .askTime:
            let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short)
            speakVoiceFeedback(kk ? "Қазір сағат \(time)" : "Сейчас \(time)", language: lang)

        // SOS
        case .sos:
            triggerSOS()

        // Camera commands — trigger camera describe with specific focus
        case .describeScene:
            triggerCameraDescribe(focusHint: nil)

        case .scanMedicine:
            activeMode = .reading
            triggerCameraDescribe(focusHint: kk
                ? "Дәрі, препарат немесе таблетка туралы ақпаратты оқы: атауы, мөлшері, қолдану тәсілі."
                : "Прочитай информацию о лекарстве: название, дозировку, способ применения.")

        case .readText:
            activeMode = .reading
            triggerCameraDescribe(focusHint: kk
                ? "Алдымдағы мәтінді толық оқы."
                : "Прочитай текст полностью.")

        case .scanBarcode:
            activeMode = .shopping
            triggerCameraDescribe(focusHint: kk
                ? "Штрих-кодты немесе өнімнің атауын тап, бағасын немесе жарамдылық мерзімін айт."
                : "Найди штрихкод или название продукта, назови цену или срок годности.")

        case .startVideoRecording:
            cameraService.startVideoRecording()

        case .stopVideoRecording:
            cameraService.stopVideoRecording()

        // UI commands — forward to view
        case .settings:
            speakVoiceFeedback(JanarymVoice.shared.settingsOpened(), language: lang)
            uiCommand = cmd

        case .medCard:
            speakVoiceFeedback(JanarymVoice.shared.medCardOpened(), language: lang)
            uiCommand = cmd

        case .readMedCard:
            readMedCardAloud(language: lang)

        case .back, .whereIsParent:
            uiCommand = cmd

        // Navigation mode toggle
        case .navigation:
            activeMode = .navigation
            let phrase = kk
                ? "Навигация режимі қосылды. Қайда барайын деп тұрсыз?"
                : "Режим навигации включён. Куда хотите пойти?"
            speakVoiceFeedback(phrase, language: lang)

        case .arGlasses:
            activeMode = .arGlasses
            let phrase = kk
                ? "AR көзілдірік режимі қосылды. Дауыспен басқарыңыз."
                : "Режим AR очков включён. Управляйте голосом."
            speakVoiceFeedback(phrase, language: lang)

        case .whereAmI:
            announceCurrentLocation(language: lang)

        case .wakeWord:
            HapticService.shared.single()
        }
    }

    /// Read out the user's current address via TTS. Falls back to coordinates if no geocode yet.
    private func announceCurrentLocation(language lang: DetectedLanguage) {
        let kk = lang == .kazakh
        if !locationService.isGranted {
            locationService.start()
            speakVoiceFeedback(kk
                ? "Орналасу рұқсатын сұрап жатырмын."
                : "Запрашиваю разрешение на геолокацию.",
                language: lang)
            return
        }
        locationService.start()

        if !locationService.address.isEmpty {
            let prefix = kk ? "Сіз қазір" : "Вы сейчас"
            speakVoiceFeedback("\(prefix) \(locationService.address).", language: lang)
        } else if let loc = locationService.location {
            let lat = String(format: "%.4f", loc.coordinate.latitude)
            let lon = String(format: "%.4f", loc.coordinate.longitude)
            speakVoiceFeedback(kk
                ? "Координаттарым: \(lat), \(lon)."
                : "Мои координаты: \(lat), \(lon).",
                language: lang)
        } else {
            speakVoiceFeedback(kk
                ? "Орналасуды іздеп жатырмын. Бірнеше секундтан кейін қайта сұраңыз."
                : "Определяю местоположение. Попробуйте через пару секунд.",
                language: lang)
        }
    }

    /// Pause VoiceCommandService (AVAudioEngine) then speak — prevents audio resource conflict.
    func speakVoiceFeedback(_ text: String, language: DetectedLanguage) {
        pendingVoiceCommandResumeAfterLocalSpeech = true
        voiceCommands.pause()
        AudioSessionManager.activate(.idle, force: true)
        ttsService.speak(text, language: language)
    }

    func speakGPTFeedback(_ text: String) {
        Task { @MainActor [weak self] in
            await self?.realtimeService.speakText(text, affectsState: false)
        }
    }

    func readMedCardAloud(language: DetectedLanguage? = nil) {
        let lang = language ?? (onboarding.profile.language == .kazakh ? .kazakh : .russian)
        let kk = lang == .kazakh
        let text = MedCardViewModel.shared.spokenSummary(kk: kk)
            ?? JanarymVoice.shared.medCardReadoutUnavailable()
        liveResponseText = text
        speakVoiceFeedback(text, language: lang)
    }

    private func scheduleVideoStartAnnouncement() {
        videoStartAnnouncementTask?.cancel()
        let lang: DetectedLanguage = onboarding.profile.language == .kazakh ? .kazakh : .russian
        let phrase = JanarymVoice.shared.videoStartedAnnouncement()

        videoStartAnnouncementTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard let self, !Task.isCancelled, self.cameraService.isVideoRecording else { return }
            self.speakVoiceFeedback(phrase, language: lang)
        }
    }

    private func currentVisionFrame(maxEdge: CGFloat) -> Data? {
        if activeMode == .arGlasses {
            return esp32Camera.latestSnapshot
        }
        return cameraService.captureCurrentFrameJPEG(maxEdge: maxEdge)
    }

    private func finishPTTResponse(with frameJPEG: Data?) {
        let responseFrame = frameJPEG ?? capturedFrameAtPTTStart
        if activeMode == .arGlasses, responseFrame == nil {
            let lang: DetectedLanguage = onboarding.profile.language == .kazakh ? .kazakh : .russian
            capturedFrameAtPTTStart = nil
            mode = .idle
            voiceCommands.resume()
            speakVoiceFeedback(
                lang == .kazakh
                    ? "AR көзілдірік қосылмаған. WiFi мен IP-ді тексеріңіз."
                    : "AR очки не подключены. Проверьте WiFi и IP.",
                language: lang
            )
            return
        }

        if let responseFrame {
            UserPresenceService.shared.uploadPhotoAndPresence(jpegData: responseFrame)
        }
        realtimeService.stopPTTAndRespond(frameJPEG: responseFrame)
        capturedFrameAtPTTStart = nil

        pttProcessingTimeout = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            guard let self, !Task.isCancelled, self.mode == .processing else { return }
            self.mode = .idle
        }
    }

    /// Public entry point — ChildMainView uses this for voice commands too.
    func triggerCameraDescribe(focusHint: String?) {
        guard isMainViewVisible else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            let prompt = focusHint.map { "\(AppConfig.systemPrompt)\n\($0)" }
            let frame: Data?
            if self.activeMode == .arGlasses {
                if let cachedSnapshot = self.esp32Camera.latestSnapshot {
                    frame = cachedSnapshot
                } else {
                    frame = await esp32Camera.fetchSnapshot()
                }
                if frame == nil {
                    let lang: DetectedLanguage = onboarding.profile.language == .kazakh ? .kazakh : .russian
                    speakVoiceFeedback(
                        lang == .kazakh
                            ? "AR көзілдірік қосылмаған. WiFi мен IP-ді тексеріңіз."
                            : "AR очки не подключены. Проверьте WiFi и IP.",
                        language: lang
                    )
                    return
                }
            } else {
                frame = cameraService.captureCurrentFrameJPEG(maxEdge: 512)
            }
            await self.realtimeService.describeCamera(frameJPEG: frame, promptOverride: prompt)
        }
    }

    private func observeLanguageChanges() {
        onboarding.$profile
            .map(\.language)
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.ttsService.stop()
                self.liveTranscript = ""
                self.liveResponseText = ""
                self.errorMessage = nil
                self.mode = .idle
                self.realtimeService.handleLanguageChange()
            }
            .store(in: &cancellables)
    }

    private func ensureCallbacks() {
        guard !callbacksReady else { return }
        callbacksReady = true

        // Inject shared TTS so realtimeService and coordinator hit the same synth
        // (dual instances caused delegate races that silenced AI speech).
        realtimeService.speechService = ttsService

        // Provide location context to the AI when navigation mode is active
        realtimeService.extraContextProvider = { [weak self] in
            guard let self else { return "" }
            guard self.activeMode == .navigation else { return "" }
            return self.locationService.locationContext
        }

        realtimeService.onResponseText = { [weak self] text in
            guard let self else { return }
            self.liveResponseText = text
        }

        realtimeService.onTranscription = { [weak self] text in
            self?.liveTranscript = text
        }

        realtimeService.onFailure = { [weak self] message in
            guard let self else { return }
            self.errorMessage = message
            self.liveResponseText = message
            self.mode = .error
        }

        // Pause VoiceCommandService (AVAudioEngine) right before TTS speaks
        realtimeService.onWillSpeak = { [weak self] in
            self?.voiceCommands.pause()
        }

        realtimeService.onDidFinishSpeaking = { [weak self] affectedState in
            guard let self else { return }
            guard !affectedState else { return }
            if self.mode != .recording && self.mode != .processing {
                self.voiceCommands.resume()
            }
        }

        ttsService.onFinished = { [weak self] in
            guard let self else { return }
            let shouldResumeVoiceCommands = self.pendingVoiceCommandResumeAfterLocalSpeech
            self.pendingVoiceCommandResumeAfterLocalSpeech = false
            if shouldResumeVoiceCommands,
               self.mode != .recording,
               self.mode != .processing {
                self.voiceCommands.resume()
            }
            // Don't reset state if PTT just took over (stop() fires onFinished async on
            // main queue, landing here AFTER startPTT set mode=.recording — without this
            // guard voiceCommands.resume() restarts AVAudioEngine and kills SFSpeech).
            if self.mode == .recording || self.mode == .processing { return }
            self.realtimeService.markSpeechFinished()
        }

        realtimeService.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] realtimeState in
                guard let self else { return }
                switch realtimeState {
                case .idle:
                    // Don't auto-reset .recording — it's driven explicitly by startPTT/
                    // stopPTT. Transient state=.idle during startPTT (from connect()
                    // firing before beginSTTRecording publishes .recording) would
                    // otherwise flip us back to idle before STT actually starts.
                    if self.mode == .processing || self.mode == .speaking {
                        self.mode = .idle
                    }
                case .recording:
                    self.mode = .recording
                case .processing:
                    self.mode = .processing
                case .speaking:
                    self.mode = .speaking
                default:
                    break
                }
            }
            .store(in: &cancellables)
    }
}
