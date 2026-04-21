import AVFoundation

enum SystemVoiceResolver {
    private static let maleHints = [
        "aaron", "alex", "daniel", "grandpa", "rocko", "reed", "nicky",
        "oleg", "yuri", "yuriy", "maxim", "damir", "nurlan", "sergey", "timur"
    ]

    static func availableVoices(for language: UserProfile.Language) -> [AVSpeechSynthesisVoice] {
        let codes = exactLanguageCodes(for: language)
        return AVSpeechSynthesisVoice.speechVoices()
            .filter { voice in codes.contains(voice.language) }
            .sorted(by: compareVoices)
    }

    static func resolveVoice(
        language: UserProfile.Language,
        selectedIdentifier: String?
    ) -> AVSpeechSynthesisVoice? {
        resolveVoice(languageCodes: preferredLanguageCodes(for: language),
                     exactCodes: exactLanguageCodes(for: language),
                     selectedIdentifier: selectedIdentifier)
    }

    static func resolveVoice(
        language: DetectedLanguage,
        selectedIdentifier: String?
    ) -> AVSpeechSynthesisVoice? {
        resolveVoice(languageCodes: preferredLanguageCodes(for: language),
                     exactCodes: exactLanguageCodes(for: language),
                     selectedIdentifier: selectedIdentifier)
    }

    static func voiceMatchesLanguage(
        _ voice: AVSpeechSynthesisVoice,
        language: UserProfile.Language
    ) -> Bool {
        exactLanguageCodes(for: language).contains(voice.language)
    }

    private static func resolveVoice(
        languageCodes: [String],
        exactCodes: [String],
        selectedIdentifier: String?
    ) -> AVSpeechSynthesisVoice? {
        let allVoices = AVSpeechSynthesisVoice.speechVoices()

        if let selectedIdentifier,
           !selectedIdentifier.isEmpty,
           let selectedVoice = AVSpeechSynthesisVoice(identifier: selectedIdentifier),
           exactCodes.contains(selectedVoice.language) {
            return selectedVoice
        }

        for code in languageCodes {
            let matching = allVoices
                .filter { $0.language == code }
                .sorted(by: compareVoices)

            if let siriMale = matching.first(where: isSiriMaleVoice) {
                return siriMale
            }

            if let male = matching.first(where: isMaleVoice) {
                return male
            }
        }

        for code in languageCodes {
            let matching = allVoices
                .filter { $0.language == code }
                .sorted(by: compareVoices)
            if let preferred = matching.first {
                return preferred
            }
        }

        return allVoices.sorted(by: compareVoices).first
            ?? AVSpeechSynthesisVoice(language: languageCodes.first ?? "ru-RU")
    }

    private static func exactLanguageCodes(for language: UserProfile.Language) -> [String] {
        switch language {
        case .kazakh:
            return ["kk-KZ"]
        case .russian:
            return ["ru-RU"]
        }
    }

    private static func exactLanguageCodes(for language: DetectedLanguage) -> [String] {
        switch language {
        case .kazakh:
            return ["kk-KZ"]
        case .russian:
            return ["ru-RU"]
        case .english:
            return ["en-US"]
        }
    }

    private static func preferredLanguageCodes(for language: UserProfile.Language) -> [String] {
        switch language {
        case .kazakh:
            return ["kk-KZ", "ru-RU", "en-US"]
        case .russian:
            return ["ru-RU", "kk-KZ", "en-US"]
        }
    }

    private static func preferredLanguageCodes(for language: DetectedLanguage) -> [String] {
        switch language {
        case .kazakh:
            return ["kk-KZ", "ru-RU", "en-US"]
        case .russian:
            return ["ru-RU", "kk-KZ", "en-US"]
        case .english:
            return ["en-US", "ru-RU", "kk-KZ"]
        }
    }

    private static func compareVoices(_ lhs: AVSpeechSynthesisVoice, _ rhs: AVSpeechSynthesisVoice) -> Bool {
        let lhsScore = score(for: lhs)
        let rhsScore = score(for: rhs)
        if lhsScore != rhsScore {
            return lhsScore > rhsScore
        }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }

    private static func score(for voice: AVSpeechSynthesisVoice) -> Int {
        var value = voice.quality.rawValue * 100
        if isSiriMaleVoice(voice) {
            value += 50
        } else if isMaleVoice(voice) {
            value += 25
        }
        return value
    }

    private static func isSiriMaleVoice(_ voice: AVSpeechSynthesisVoice) -> Bool {
        let haystack = searchableVoiceDescription(for: voice)
        return haystack.contains("siri") && maleHints.contains(where: haystack.contains)
    }

    private static func isMaleVoice(_ voice: AVSpeechSynthesisVoice) -> Bool {
        let haystack = searchableVoiceDescription(for: voice)
        return maleHints.contains(where: haystack.contains)
    }

    private static func searchableVoiceDescription(for voice: AVSpeechSynthesisVoice) -> String {
        "\(voice.name) \(voice.identifier)".lowercased()
    }
}

final class SpeechSynthesizerService: NSObject, ObservableObject {

    @Published var isSpeaking = false

    var onFinished: (() -> Void)?

    private let synth = AVSpeechSynthesizer()

    override init() {
        super.init()
        synth.delegate = self
    }

    // MARK: - Public

    func speak(_ text: String, language: DetectedLanguage) {
        guard !text.isEmpty else { onFinished?(); return }
        // Caller (speakLocally) already set up the audio session.
        // Stop any in-progress utterance immediately before queuing a new one.
        if synth.isSpeaking {
            synth.stopSpeaking(at: .immediate)
        }
        isSpeaking = true

        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = OnboardingStore.shared.profile.speechRate.avPreviewRate
        utterance.pitchMultiplier = 0.76
        utterance.volume = 1.0
        utterance.preUtteranceDelay = 0.05
        utterance.postUtteranceDelay = 0.04
        utterance.voice = selectedVoice(for: language)

        synth.speak(utterance)
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .word) }
        isSpeaking = false
    }

    // MARK: - Available voices (for Settings UI)

    static func availableVoices(for language: DetectedLanguage) -> [AVSpeechSynthesisVoice] {
        switch language {
        case .kazakh:
            return SystemVoiceResolver.availableVoices(for: .kazakh)
        case .russian:
            return SystemVoiceResolver.availableVoices(for: .russian)
        case .english:
            return []
        }
    }

    static var kazakhVoices: [AVSpeechSynthesisVoice] {
        availableVoices(for: .kazakh)
    }

    // MARK: - Voice selection (user pick → identifier stored in profile)

    private func selectedVoice(for language: DetectedLanguage) -> AVSpeechSynthesisVoice? {
        SystemVoiceResolver.resolveVoice(
            language: language,
            selectedIdentifier: OnboardingStore.shared.profile.selectedVoiceIdentifier
        )
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension SpeechSynthesizerService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.onFinished?()
        }
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.onFinished?()
        }
    }
}
