import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import 'user_profile.dart';

/// Assistant processing state
enum AssistantMode {
  idle, recording, processing, speaking, error;

  String localizedTitle(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.kazakh:
        switch (this) {
          case AssistantMode.idle: return 'Дайын';
          case AssistantMode.recording: return 'Тыңдап жатырмын...';
          case AssistantMode.processing: return 'Ойланып жатырмын...';
          case AssistantMode.speaking: return 'Айтып жатырмын...';
          case AssistantMode.error: return 'Қате';
        }
      case AppLanguage.russian:
        switch (this) {
          case AssistantMode.idle: return 'Готово';
          case AssistantMode.recording: return 'Слушаю...';
          case AssistantMode.processing: return 'Думаю...';
          case AssistantMode.speaking: return 'Говорю...';
          case AssistantMode.error: return 'Ошибка';
        }
      case AppLanguage.english:
        switch (this) {
          case AssistantMode.idle: return 'Ready';
          case AssistantMode.recording: return 'Listening...';
          case AssistantMode.processing: return 'Thinking...';
          case AssistantMode.speaking: return 'Speaking...';
          case AssistantMode.error: return 'Error';
        }
    }
  }

  Color get color {
    switch (this) {
      case AssistantMode.idle: return AppTheme.primary;
      case AssistantMode.recording: return AppTheme.recording;
      case AssistantMode.processing: return AppTheme.processing;
      case AssistantMode.speaking: return AppTheme.speaking;
      case AssistantMode.error: return AppTheme.error;
    }
  }
}

/// App feature mode
enum AppMode {
  general, navigation, security, shopping, reading, arGlasses;

  IconData get icon {
    switch (this) {
      case AppMode.general: return Icons.mic;
      case AppMode.navigation: return Icons.map;
      case AppMode.security: return Icons.shield;
      case AppMode.shopping: return Icons.shopping_cart;
      case AppMode.reading: return Icons.description;
      case AppMode.arGlasses: return Icons.visibility;
    }
  }

  String localizedName(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.kazakh:
        switch (this) {
          case AppMode.general: return 'Жалпы';
          case AppMode.navigation: return 'Навигация';
          case AppMode.security: return 'Қауіпсіздік';
          case AppMode.shopping: return 'Сауда';
          case AppMode.reading: return 'Мәтін оқу';
          case AppMode.arGlasses: return 'AR Көзілдірік';
        }
      case AppLanguage.russian:
        switch (this) {
          case AppMode.general: return 'Общий';
          case AppMode.navigation: return 'Навигация';
          case AppMode.security: return 'Безопасность';
          case AppMode.shopping: return 'Покупки';
          case AppMode.reading: return 'Чтение';
          case AppMode.arGlasses: return 'AR Очки';
        }
      case AppLanguage.english:
        switch (this) {
          case AppMode.general: return 'General';
          case AppMode.navigation: return 'Navigation';
          case AppMode.security: return 'Security';
          case AppMode.shopping: return 'Shopping';
          case AppMode.reading: return 'Reading';
          case AppMode.arGlasses: return 'AR Glasses';
        }
    }
  }

  String get modeKey {
    switch (this) {
      case AppMode.general: return 'general';
      case AppMode.navigation: return 'navigation';
      case AppMode.security: return 'antiscam';
      case AppMode.shopping: return 'shopping';
      case AppMode.reading: return 'reading';
      case AppMode.arGlasses: return 'arglasses';
    }
  }
}
