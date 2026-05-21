import '../models/user_profile.dart';

/// Voice command types recognized by the app
enum VoiceCommand {
  openSettings,
  openMedCard,
  toggleTorch,
  sendSOS,
  switchMode,
  help,
  none;
}

/// Result of voice command parsing
class VoiceCommandResult {
  final VoiceCommand command;
  final String? parameter;
  VoiceCommandResult(this.command, {this.parameter});
}

/// Parses transcript text and detects voice commands in 3 languages
class VoiceCommandProcessor {
  VoiceCommandProcessor._();

  static VoiceCommandResult parse(String transcript, AppLanguage language) {
    final text = transcript.toLowerCase().trim();
    if (text.isEmpty) return VoiceCommandResult(VoiceCommand.none);

    // Settings commands
    if (_matches(text, [
      'баптаулар', 'баптау аш', 'баптауларды аш',
      'настройки', 'открой настройки', 'настройки открой',
      'settings', 'open settings',
    ])) {
      return VoiceCommandResult(VoiceCommand.openSettings);
    }

    // Med card commands
    if (_matches(text, [
      'медкарта', 'мед карта', 'медициналық карта',
      'медицинская карта', 'мед карта',
      'medical card', 'med card',
    ])) {
      return VoiceCommandResult(VoiceCommand.openMedCard);
    }

    // Torch commands
    if (_matches(text, [
      'фонарик', 'фонарик қос', 'фонарик өшір', 'фонарь',
      'фонарик включи', 'фонарик выключи', 'включи фонарик', 'выключи фонарик',
      'flashlight', 'torch', 'turn on flashlight', 'turn off flashlight',
    ])) {
      return VoiceCommandResult(VoiceCommand.toggleTorch);
    }

    // SOS commands
    if (_matches(text, [
      'сос', 'көмек', 'жәрдем', 'құтқарыңдар',
      'помощь', 'спасите', 'сос',
      'sos', 'help me', 'emergency',
    ])) {
      return VoiceCommandResult(VoiceCommand.sendSOS);
    }

    // Mode switch commands
    if (_containsAny(text, ['режим', 'mode'])) {
      if (_containsAny(text, ['навигация', 'navigation'])) {
        return VoiceCommandResult(VoiceCommand.switchMode, parameter: 'navigation');
      }
      if (_containsAny(text, ['қауіпсіздік', 'безопасность', 'security'])) {
        return VoiceCommandResult(VoiceCommand.switchMode, parameter: 'security');
      }
      if (_containsAny(text, ['сауда', 'покупки', 'shopping'])) {
        return VoiceCommandResult(VoiceCommand.switchMode, parameter: 'shopping');
      }
      if (_containsAny(text, ['мәтін', 'оқу', 'чтение', 'reading'])) {
        return VoiceCommandResult(VoiceCommand.switchMode, parameter: 'reading');
      }
      if (_containsAny(text, ['жалпы', 'общий', 'general'])) {
        return VoiceCommandResult(VoiceCommand.switchMode, parameter: 'general');
      }
      return VoiceCommandResult(VoiceCommand.switchMode);
    }

    // Direct mode names without "режим"
    if (text == 'навигация' || text == 'navigation') {
      return VoiceCommandResult(VoiceCommand.switchMode, parameter: 'navigation');
    }

    // Help commands
    if (_matches(text, [
      'не істей аласың', 'не білесің', 'көмек',
      'что ты умеешь', 'что можешь', 'помощь',
      'what can you do', 'help',
    ])) {
      return VoiceCommandResult(VoiceCommand.help);
    }

    return VoiceCommandResult(VoiceCommand.none);
  }

  /// Returns true if text matches any of the keywords (exact or substring)
  static bool _matches(String text, List<String> keywords) {
    return keywords.any((kw) =>
        text == kw ||
        text.startsWith('$kw ') ||
        text.endsWith(' $kw') ||
        text.contains(' $kw '));
  }

  /// Returns true if text contains any of the keywords
  static bool _containsAny(String text, List<String> keywords) {
    return keywords.any((kw) => text.contains(kw));
  }

  /// Returns a help message listing available commands
  static String helpMessage(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.kazakh:
        return 'Дауыс командалары: "баптаулар аш", "медкарта", "фонарик", "СОС", '
            '"навигация режимі", "сауда режимі", "мәтін оқу режимі"';
      case AppLanguage.russian:
        return 'Голосовые команды: "настройки", "мед карта", "фонарик", "СОС", '
            '"режим навигации", "режим покупок", "режим чтения"';
      case AppLanguage.english:
        return 'Voice commands: "open settings", "medical card", "flashlight", "SOS", '
            '"navigation mode", "shopping mode", "reading mode"';
    }
  }
}
