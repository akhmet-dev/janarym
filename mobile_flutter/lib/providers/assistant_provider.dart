import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:record/record.dart' as rec;
import 'package:path_provider/path_provider.dart';
import '../models/assistant_mode.dart';
import '../models/user_profile.dart';
import '../l10n/app_text.dart';
import '../providers/onboarding_provider.dart';
import '../services/openai_service.dart';
import '../services/tts_service.dart';
import '../services/network_monitor.dart';
import '../core/app_config.dart';
import '../core/voice_commands.dart';
import '../core/janarym_voice.dart';

/// Central coordinator managing the assistant lifecycle:
/// camera → PTT recording → STT → GPT → TTS playback.
class AssistantProvider extends ChangeNotifier {
  // ─── State ───
  AssistantMode _mode = AssistantMode.idle;
  AppMode _activeMode = AppMode.general;
  String _liveTranscript = '';
  String _liveResponseText = '';
  String? _errorMessage;
  bool _isOfflineMode = false;
  bool _isTorchOn = false;

  final StreamController<String> _navigationStreamController = StreamController<String>.broadcast();

  AssistantMode get mode => _mode;
  AppMode get activeMode => _activeMode;
  String get liveTranscript => _liveTranscript;
  String get liveResponseText => _liveResponseText;
  String? get errorMessage => _errorMessage;
  bool get isOfflineMode => _isOfflineMode;
  bool get isTorchOn => _isTorchOn;

  Stream<String> get navigationStream => _navigationStreamController.stream;

  // ─── Services ───
  CameraController? cameraController;
  final TTSService ttsService = TTSService();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _speechAvailable = false;

  // ─── Audio Recording (Whisper STT) ───
  final rec.AudioRecorder _recorder = rec.AudioRecorder();
  bool _isRecordingAudio = false;
  String? _audioPath;

  // ─── Private ───
  Uint8List? _capturedFrameAtPTTStart;

  // ─── Real-Time Tracking & Telemetry State ───
  StreamSubscription<Position>? _positionSubscription;
  Position? _lastSentPosition;
  DateTime? _lastSentTime;
  final Battery _battery = Battery();

  double _currentSpeed = 0.0;
  String _transportType = '📍 На месте';
  int _batteryLevel = 100;
  bool _isTracking = false;

  double get currentSpeed => _currentSpeed;
  String get transportType => _transportType;
  int get batteryLevel => _batteryLevel;
  bool get isTracking => _isTracking;

  /// Starts real-time location tracking for a child user.
  Future<void> startChildLocationTracking(String childUid) async {
    if (_isTracking) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint('Location permissions are denied');
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      debugPrint('Location permissions are permanently denied');
      return;
    }

    _isTracking = true;
    notifyListeners();

    final locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      _processLocationUpdate(position, childUid);
    }, onError: (error) {
      debugPrint('Location stream error: $error');
    });
  }

  /// Stops real-time location tracking.
  void stopChildLocationTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _isTracking = false;
    _lastSentPosition = null;
    _lastSentTime = null;
    notifyListeners();
  }

  /// Process location updates with Smart Ping battery saving logic,
  /// transport classification, telemetry collection, and Firestore syncing.
  Future<void> _processLocationUpdate(Position position, String childUid) async {
    final double speedKmH = position.speed * 3.6;
    final int batteryLevel = await _getBatteryLevel();
    final String transportType = _classifyTransport(speedKmH);
    final bool isMoving = speedKmH > 0.1;

    final now = DateTime.now();
    bool shouldSend = false;

    if (_lastSentPosition == null || _lastSentTime == null) {
      shouldSend = true;
    } else {
      final double distance = Geolocator.distanceBetween(
        _lastSentPosition!.latitude,
        _lastSentPosition!.longitude,
        position.latitude,
        position.longitude,
      );

      // Smart Ping logic: Displacement >= 3m or speed > 0.5 km/h triggers immediate high frequency sending.
      // Otherwise, we wait for a heartbeat interval of 3 minutes.
      if (speedKmH > 0.5 || distance >= 3.0) {
        shouldSend = true;
      } else {
        final durationSinceLastSend = now.difference(_lastSentTime!);
        if (durationSinceLastSend.inMinutes >= 3) {
          shouldSend = true;
        }
      }
    }

    if (shouldSend) {
      _lastSentPosition = position;
      _lastSentTime = now;
      _currentSpeed = speedKmH;
      _transportType = transportType;
      _batteryLevel = batteryLevel;
      notifyListeners();

      final data = {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'speed': speedKmH,
        'transportType': transportType,
        'batteryLevel': batteryLevel,
        'isMoving': isMoving,
        'lastUpdated': FieldValue.serverTimestamp(),
      };

      try {
        final docRef1 = FirebaseFirestore.instance
            .collection('users')
            .doc(childUid)
            .collection('status')
            .doc('status');
        
        final docRef2 = FirebaseFirestore.instance
            .collection('users')
            .doc(childUid)
            .collection('status')
            .doc('current');

        final batch = FirebaseFirestore.instance.batch();
        batch.set(docRef1, data, SetOptions(merge: true));
        batch.set(docRef2, data, SetOptions(merge: true));
        await batch.commit();
        
        debugPrint('Firestore tracking telemetry synchronized successfully');
      } catch (e) {
        debugPrint('Firestore tracking sync error: $e');
      }
    }
  }

  Future<int> _getBatteryLevel() async {
    try {
      return await _battery.batteryLevel;
    } catch (e) {
      debugPrint('Battery level fetch error: $e');
      return 100;
    }
  }

  String _classifyTransport(double speedKmH) {
    if (speedKmH <= 0.05) {
      return '📍 На месте';
    } else if (speedKmH > 0.05 && speedKmH <= 6.0) {
      return '🚶‍♂️ Пешком';
    } else if (speedKmH > 6.0 && speedKmH <= 18.0) {
      return '🏃‍♂️ Бег / Самокат';
    } else {
      return '🚌 В транспорте (Автобус/Такси)';
    }
  }

  AssistantProvider() {
    _initNetworkMonitor();
    _initTTSCallbacks();

    // Global completion listener for _audioPlayer to prevent race conditions or hangs
    _audioPlayer.onPlayerComplete.listen((_) {
      if (_mode == AssistantMode.speaking) {
        _mode = AssistantMode.idle;
        notifyListeners();
      }
    });
  }

  void _initNetworkMonitor() {
    NetworkMonitor.shared.addListener(() {
      _isOfflineMode = !NetworkMonitor.shared.isConnected;
      notifyListeners();
    });
  }

  void _initTTSCallbacks() {
    ttsService.onFinished = () {
      if (_mode == AssistantMode.speaking) {
        _mode = AssistantMode.idle;
        notifyListeners();
      }
    };
  }

  // ─── Camera ───

  Future<void> initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      // Prefer back camera
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await cameraController!.initialize();
      notifyListeners();
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  Future<Uint8List?> captureFrame() async {
    if (cameraController == null || !cameraController!.value.isInitialized) {
      return null;
    }
    try {
      final file = await cameraController!.takePicture();
      return await file.readAsBytes();
    } catch (e) {
      debugPrint('Frame capture error: $e');
      return null;
    }
  }

  Future<void> toggleTorch() async {
    if (cameraController == null || !cameraController!.value.isInitialized) return;
    try {
      _isTorchOn = !_isTorchOn;
      await cameraController!.setFlashMode(_isTorchOn ? FlashMode.torch : FlashMode.off);
      notifyListeners();
    } catch (e) {
      debugPrint('Flashlight toggle error: $e');
    }
  }

  // ─── Mode Change ───

  void setActiveMode(AppMode mode) {
    _activeMode = mode;
    notifyListeners();
  }

  // ─── PTT (Push-to-Talk) ───

  Future<void> startPTT() async {
    _mode = AssistantMode.recording;
    _liveTranscript = '';
    _liveResponseText = '';
    _errorMessage = null;
    _isRecordingAudio = false;
    notifyListeners();

    // Capture frame at start
    _capturedFrameAtPTTStart = await captureFrame();

    // Check if we prefer server STT and are online
    if (AppConfig.preferServerSTTForKazakhRussian && !_isOfflineMode) {
      try {
        if (await _recorder.hasPermission()) {
          final tempDir = await getTemporaryDirectory();
          _audioPath = '${tempDir.path}/speech_rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
          
          await _recorder.start(
            const rec.RecordConfig(
              encoder: rec.AudioEncoder.aacLc,
              sampleRate: 16000,
              bitRate: 64000,
            ),
            path: _audioPath!,
          );
          _isRecordingAudio = true;
          debugPrint('Whisper Audio recording started at: $_audioPath');
          return;
        }
      } catch (e) {
        debugPrint('Failed to start Whisper audio recording: $e');
        // fall through to native STT fallback
      }
    }

    // Initialize speech if needed
    if (!_speechAvailable) {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            // Speech stopped naturally
          }
        },
        onError: (error) {
          debugPrint('STT error: $error');
        },
      );
    }

    if (!_speechAvailable) {
      // Fallback: skip STT, just capture frame
      _mode = AssistantMode.idle;
      notifyListeners();
      return;
    }

    // Determine locale
    final lang = OnboardingProvider.shared.currentLanguage;
    String localeId;
    switch (lang) {
      case AppLanguage.kazakh: localeId = 'kk-KZ'; break;
      case AppLanguage.russian: localeId = 'ru-RU'; break;
      case AppLanguage.english: localeId = 'en-US'; break;
    }

    await _speech.listen(
      localeId: localeId,
      onResult: (result) {
        _liveTranscript = result.recognizedWords;
        notifyListeners();
      },
      listenFor: Duration(seconds: AppConfig.maxRecordingDuration.toInt()),
      pauseFor: const Duration(seconds: 3),
      listenMode: stt.ListenMode.dictation,
    );
  }

  Future<void> stopPTT() async {
    if (_mode != AssistantMode.recording) {
      _mode = AssistantMode.idle;
      notifyListeners();
      return;
    }

    _mode = AssistantMode.processing;
    notifyListeners();

    // Capture final frame
    final frameJPEG = await captureFrame() ?? _capturedFrameAtPTTStart;
    _capturedFrameAtPTTStart = null;

    if (_isRecordingAudio) {
      try {
        final path = await _recorder.stop();
        _isRecordingAudio = false;
        if (path != null && path.isNotEmpty) {
          final file = File(path);
          if (await file.exists()) {
            final audioBytes = await file.readAsBytes();
            debugPrint('Transcribing Whisper audio, size: ${audioBytes.length} bytes');
            final whisperTranscript = await OpenAIService.shared.transcribeAudio(audioBytes);
            _liveTranscript = whisperTranscript.trim();
            debugPrint('Whisper transcribed: "$_liveTranscript"');
            try {
              await file.delete();
            } catch (e) {
              debugPrint('Failed to delete temporary audio file: $e');
            }
          }
        }
      } catch (e) {
        debugPrint('Whisper transcription error: $e');
        _liveTranscript = '';
      }
    } else {
      await _speech.stop();
    }

    final transcript = _liveTranscript.trim();
    final lang = OnboardingProvider.shared.currentLanguage;

    if (transcript.isNotEmpty) {
      final cmdResult = VoiceCommandProcessor.parse(transcript, lang);
      if (cmdResult.command != VoiceCommand.none) {
        debugPrint('Voice command detected: ${cmdResult.command}');
        await _executeVoiceCommand(cmdResult, lang);
        return;
      }
    }

    if (transcript.isEmpty && frameJPEG != null) {
      // No speech detected, but we have a frame — describe the scene
      final defaultPrompt = lang == AppLanguage.kazakh
          ? 'Алдымда не тұр? Қысқа әрі нақты сипаттап бер.'
          : lang == AppLanguage.russian
              ? 'Что передо мной? Опиши коротко и понятно.'
              : 'What is in front of me? Describe it briefly.';
      await _processRequest(defaultPrompt, frameJPEG);
    } else if (transcript.isNotEmpty) {
      await _processRequest(transcript, frameJPEG);
    } else {
      _mode = AssistantMode.idle;
      notifyListeners();
    }
  }

  Future<void> _executeVoiceCommand(VoiceCommandResult result, AppLanguage lang) async {
    final voiceHelper = JanarymVoice.shared;
    final detLang = lang.detectedLanguage;

    switch (result.command) {
      case VoiceCommand.openSettings:
        _liveResponseText = voiceHelper.settingsOpened(language: detLang);
        _navigationStreamController.add('settings');
        await speakText(_liveResponseText);
        break;

      case VoiceCommand.openMedCard:
        _liveResponseText = voiceHelper.medCardOpened(language: detLang);
        _navigationStreamController.add('medcard');
        await speakText(_liveResponseText);
        break;

      case VoiceCommand.toggleTorch:
        await toggleTorch();
        _liveResponseText = _isTorchOn
            ? voiceHelper.torchOn(language: detLang)
            : voiceHelper.torchOff(language: detLang);
        await speakText(_liveResponseText);
        break;

      case VoiceCommand.sendSOS:
        _liveResponseText = voiceHelper.sosSent(language: detLang);

        // Write SOS telemetry to Firestore if online & Firebase available
        try {
          Firebase.app();
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('alerts').add({
              'type': 'SOS',
              'timestamp': FieldValue.serverTimestamp(),
              'status': 'active',
            });
            debugPrint('SOS alert written to Firestore');
          }
        } catch (e) {
          debugPrint('Could not write SOS alert to Firestore: $e');
        }

        await speakText(_liveResponseText);
        break;

      case VoiceCommand.switchMode:
        final param = result.parameter;
        AppMode targetMode = AppMode.general;
        if (param == 'navigation') targetMode = AppMode.navigation;
        else if (param == 'security') targetMode = AppMode.security;
        else if (param == 'shopping') targetMode = AppMode.shopping;
        else if (param == 'reading') targetMode = AppMode.reading;
        else if (param == 'general') targetMode = AppMode.general;

        setActiveMode(targetMode);

        _liveResponseText = targetMode.localizedName(lang);
        await speakText(_liveResponseText);
        break;

      case VoiceCommand.help:
        _liveResponseText = VoiceCommandProcessor.helpMessage(lang);
        await speakText(_liveResponseText);
        break;

      case VoiceCommand.none:
        _mode = AssistantMode.idle;
        notifyListeners();
        break;
    }
  }

  void toggleVoiceCapture() {
    switch (_mode) {
      case AssistantMode.recording:
        stopPTT();
        break;
      case AssistantMode.idle:
      case AssistantMode.error:
      case AssistantMode.speaking:
        stopSpeechPlayback();
        startPTT();
        break;
      case AssistantMode.processing:
        break;
    }
  }

  // ─── Processing ───

  Future<void> _processRequest(String text, Uint8List? frameJPEG) async {
    try {
      String responseText;
      String? audioBase64;

      if (AppConfig.useProxy) {
        try {
          final response = await OpenAIService.shared.sendViaProxy(
            text: text,
            frameJPEG: frameJPEG,
            activeMode: _activeMode,
          );
          responseText = response.responseText;
          audioBase64 = response.audioBase64;
          _liveTranscript = response.transcript;
        } catch (e) {
          debugPrint('Proxy call failed, trying direct OpenAI: $e');
          if (AppConfig.canUseDirectOpenAI || OnboardingProvider.shared.customOpenAIKey.isNotEmpty) {
            responseText = await OpenAIService.shared.getChatResponse(
              transcript: text,
              frameJPEG: frameJPEG,
              activeMode: _activeMode,
            );
          } else {
            rethrow;
          }
        }
      } else if (AppConfig.canUseDirectOpenAI || OnboardingProvider.shared.customOpenAIKey.isNotEmpty) {
        responseText = await OpenAIService.shared.getChatResponse(
          transcript: text,
          frameJPEG: frameJPEG,
          activeMode: _activeMode,
        );
      } else {
        throw Exception('No API key configured');
      }

      _liveResponseText = responseText.trim();

      // Play TTS
      if (audioBase64 != null && audioBase64.isNotEmpty) {
        _mode = AssistantMode.speaking;
        notifyListeners();
        await _playAudioBase64(audioBase64);
      } else {
        await speakText(_liveResponseText);
      }
    } catch (e) {
      _errorMessage = e.toString();
      _mode = AssistantMode.error;
      notifyListeners();

      // Vocalize error for accessibility
      final lang = OnboardingProvider.shared.currentLanguage;
      final isKeyError = e.toString().contains('No API key configured');
      final errorSpeechText = isKeyError
          ? AppText.pick(
              'Баптауларда оупен эй ай кілті енгізілмеген. Өтінеміз, баптаулардан кілтті енгізіңіз.',
              'В настройках не указан API-ключ оупен эй ай. Пожалуйста, введите ключ в настройках.',
              en: 'No OpenAI API key is configured in settings. Please enter your API key in settings.',
              language: lang,
            )
          : AppText.pick(
              'Қате орын алды. Қайта көріңіз.',
              'Произошла ошибка. Пожалуйста, попробуйте еще раз.',
              en: 'An error occurred. Please try again.',
              language: lang,
            );

      try {
        await speakText(errorSpeechText);
      } catch (ttsErr) {
        debugPrint('Vocal error announcement failed: $ttsErr');
      }

      // Auto-recover after 4 seconds to give TTS time to speak
      Future.delayed(const Duration(seconds: 4), () {
        if (_mode == AssistantMode.error) {
          _mode = AssistantMode.idle;
          notifyListeners();
        }
      });
    }
  }

  Future<void> _playAudioBase64(String base64Audio) async {
    try {
      final bytes = base64Decode(base64Audio);
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/temp_tts_base64.mp3');
      await file.writeAsBytes(bytes);
      await _audioPlayer.play(DeviceFileSource(file.path));
    } catch (e) {
      // Fallback to synthesis
      await speakText(_liveResponseText);
    }
  }

  // ─── Synthesis Helper ───

  Future<void> speakText(String text) async {
    if (text.trim().isEmpty) return;
    await stopSpeechPlayback();

    final lang = OnboardingProvider.shared.currentLanguage;
    final detLang = lang.detectedLanguage;

    _mode = AssistantMode.speaking;
    notifyListeners();

    if (!_isOfflineMode) {
      try {
        debugPrint('Generating premium OpenAI TTS for text: "$text"');
        final bytes = await OpenAIService.shared.synthesizeSpeech(text);
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/temp_tts_synthesis.mp3');
        await file.writeAsBytes(bytes);
        await _audioPlayer.play(DeviceFileSource(file.path));
        return;
      } catch (e) {
        debugPrint('Premium TTS synthesis/playback failed: $e. Falling back to native TTS.');
      }
    }

    // Native fallback
    await ttsService.speak(text, language: detLang);
  }

  Future<void> stopSpeechPlayback() async {
    await ttsService.stop();
    await _audioPlayer.stop();
  }

  // ─── Cleanup ───

  @override
  void dispose() {
    _positionSubscription?.cancel();
    cameraController?.dispose();
    ttsService.dispose();
    _recorder.dispose();
    _speech.cancel();
    _audioPlayer.dispose();
    _navigationStreamController.close();
    super.dispose();
  }
}
