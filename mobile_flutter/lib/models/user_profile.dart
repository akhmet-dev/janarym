
/// Supported app languages
enum AppLanguage {
  kazakh,
  russian,
  english;

  String get shortLabel {
    switch (this) {
      case AppLanguage.kazakh: return 'ҚАЗ';
      case AppLanguage.russian: return 'РУС';
      case AppLanguage.english: return 'ENG';
    }
  }

  String get displayName {
    switch (this) {
      case AppLanguage.kazakh: return 'Қазақша';
      case AppLanguage.russian: return 'Русский';
      case AppLanguage.english: return 'English';
    }
  }

  String get openAILanguageCode {
    switch (this) {
      case AppLanguage.kazakh: return 'kk';
      case AppLanguage.russian: return 'ru';
      case AppLanguage.english: return 'en';
    }
  }

  String get assistantLanguageName {
    switch (this) {
      case AppLanguage.kazakh: return 'kazakh';
      case AppLanguage.russian: return 'russian';
      case AppLanguage.english: return 'english';
    }
  }

  DetectedLanguage get detectedLanguage {
    switch (this) {
      case AppLanguage.kazakh: return DetectedLanguage.kazakh;
      case AppLanguage.russian: return DetectedLanguage.russian;
      case AppLanguage.english: return DetectedLanguage.english;
    }
  }
}

enum DetectedLanguage { kazakh, russian, english }

enum SpeechRate {
  slow, normal, fast;

  double get avRate {
    switch (this) {
      case SpeechRate.slow: return 0.8;
      case SpeechRate.normal: return 1.0;
      case SpeechRate.fast: return 1.3;
    }
  }

  String display(AppLanguage lang) {
    switch (this) {
      case SpeechRate.slow: 
        return lang == AppLanguage.kazakh ? 'Баяу' : (lang == AppLanguage.russian ? 'Медленная' : 'Slow');
      case SpeechRate.normal: 
        return lang == AppLanguage.kazakh ? 'Қалыпты' : (lang == AppLanguage.russian ? 'Нормальная' : 'Normal');
      case SpeechRate.fast: 
        return lang == AppLanguage.kazakh ? 'Жылдам' : (lang == AppLanguage.russian ? 'Быстрая' : 'Fast');
    }
  }
}

enum ResponseLength {
  short, medium, long;

  String display(AppLanguage lang) {
    switch (this) {
      case ResponseLength.short: 
        return lang == AppLanguage.kazakh ? 'Қысқа' : (lang == AppLanguage.russian ? 'Короткий' : 'Short');
      case ResponseLength.medium: 
        return lang == AppLanguage.kazakh ? 'Орташа' : (lang == AppLanguage.russian ? 'Средний' : 'Medium');
      case ResponseLength.long: 
        return lang == AppLanguage.kazakh ? 'Толық' : (lang == AppLanguage.russian ? 'Подробный' : 'Detailed');
    }
  }
}

enum GPTVoice {
  coral, ash, sage, verse, ballad, ember, jupiter;

  String get openAIVoiceID {
    switch (this) {
      case GPTVoice.coral: return 'shimmer';
      case GPTVoice.ash: return 'onyx';
      case GPTVoice.sage: return 'echo';
      case GPTVoice.verse: return 'alloy';
      case GPTVoice.ballad: return 'fable';
      case GPTVoice.ember: return 'onyx';
      case GPTVoice.jupiter: return 'nova';
    }
  }

  String displayName(AppLanguage lang) {
    switch (this) {
      case GPTVoice.coral: return lang == AppLanguage.kazakh ? 'Корал (Әйел дауысы)' : (lang == AppLanguage.russian ? 'Корал (Женский)' : 'Coral (Female)');
      case GPTVoice.ash: return lang == AppLanguage.kazakh ? 'Эш (Ер дауысы)' : (lang == AppLanguage.russian ? 'Эш (Мужской)' : 'Ash (Male)');
      case GPTVoice.sage: return lang == AppLanguage.kazakh ? 'Сейдж (Ер дауысы)' : (lang == AppLanguage.russian ? 'Сейдж (Мужской)' : 'Sage (Male)');
      case GPTVoice.verse: return lang == AppLanguage.kazakh ? 'Вёрс (Ер дауысы)' : (lang == AppLanguage.russian ? 'Вёрс (Мужской)' : 'Verse (Male)');
      case GPTVoice.ballad: return lang == AppLanguage.kazakh ? 'Баллада (Ер дауысы)' : (lang == AppLanguage.russian ? 'Баллада (Мужской)' : 'Ballad (Male)');
      case GPTVoice.ember: return lang == AppLanguage.kazakh ? 'Эмбер (Ер дауысы)' : (lang == AppLanguage.russian ? 'Эмбер (Мужской)' : 'Ember (Male)');
      case GPTVoice.jupiter: return lang == AppLanguage.kazakh ? 'Юпитер (Әйел дауысы)' : (lang == AppLanguage.russian ? 'Юпитер (Женский)' : 'Jupiter (Female)');
    }
  }

  String speechDisplayName(AppLanguage lang) {
    switch (this) {
      case GPTVoice.coral: return lang == AppLanguage.kazakh ? 'Корал' : (lang == AppLanguage.russian ? 'Корал' : 'Coral');
      case GPTVoice.ash: return lang == AppLanguage.kazakh ? 'Эш' : (lang == AppLanguage.russian ? 'Эш' : 'Ash');
      case GPTVoice.sage: return lang == AppLanguage.kazakh ? 'Сейдж' : (lang == AppLanguage.russian ? 'Сейдж' : 'Sage');
      case GPTVoice.verse: return lang == AppLanguage.kazakh ? 'Вёрс' : (lang == AppLanguage.russian ? 'Вёрс' : 'Verse');
      case GPTVoice.ballad: return lang == AppLanguage.kazakh ? 'Баллада' : (lang == AppLanguage.russian ? 'Баллада' : 'Ballad');
      case GPTVoice.ember: return lang == AppLanguage.kazakh ? 'Эмбер' : (lang == AppLanguage.russian ? 'Эмбер' : 'Ember');
      case GPTVoice.jupiter: return lang == AppLanguage.kazakh ? 'Юпитер' : (lang == AppLanguage.russian ? 'Юпитер' : 'Jupiter');
    }
  }

  String announcement(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.kazakh:
        return '${speechDisplayName(lang)} дауысы таңдалды';
      case AppLanguage.russian:
        return 'Выбран голос ${speechDisplayName(lang)}';
      case AppLanguage.english:
        return '${speechDisplayName(lang)} voice selected';
    }
  }
}

enum Formality {
  formal, informal;

  String display(AppLanguage lang) {
    switch (this) {
      case Formality.formal: return lang == AppLanguage.kazakh ? 'Сіз' : (lang == AppLanguage.russian ? 'Вы' : 'Formal');
      case Formality.informal: return lang == AppLanguage.kazakh ? 'Сен' : (lang == AppLanguage.russian ? 'Ты' : 'Informal');
    }
  }
}

enum FocusMode {
  all, people, text, objects;

  String announcementText(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.kazakh:
        switch (this) {
          case FocusMode.all: return 'Жалпы фокус режимі';
          case FocusMode.people: return 'Адамдарға фокус режимі';
          case FocusMode.text: return 'Мәтінге фокус режимі';
          case FocusMode.objects: return 'Заттарға фокус режимі';
        }
      case AppLanguage.russian:
        switch (this) {
          case FocusMode.all: return 'Общий режим фокуса';
          case FocusMode.people: return 'Режим фокуса на людях';
          case FocusMode.text: return 'Режим фокуса на тексте';
          case FocusMode.objects: return 'Режим фокуса на объектах';
        }
      case AppLanguage.english:
        switch (this) {
          case FocusMode.all: return 'General focus mode';
          case FocusMode.people: return 'People focus mode';
          case FocusMode.text: return 'Text focus mode';
          case FocusMode.objects: return 'Object focus mode';
        }
    }
  }

  String promptInstruction({required AppLanguage language}) {
    final kk = language == AppLanguage.kazakh;
    switch (this) {
      case FocusMode.all: return '';
      case FocusMode.people: return kk ? ' Тек адамдарға назар аудар.' : ' Фокусируйся только на людях.';
      case FocusMode.text: return kk ? ' Тек мәтінді оқу.' : ' Читай только текст.';
      case FocusMode.objects: return kk ? ' Тек заттарға назар аудар.' : ' Описывай только объекты.';
    }
  }
}

class UserProfile {
  AppLanguage language;
  SpeechRate speechRate;
  ResponseLength responseLength;
  GPTVoice gptVoice;
  Formality formality;
  FocusMode focusMode;
  String name;
  int age;

  UserProfile({
    this.language = AppLanguage.kazakh,
    this.speechRate = SpeechRate.normal,
    this.responseLength = ResponseLength.short,
    this.gptVoice = GPTVoice.coral,
    this.formality = Formality.formal,
    this.focusMode = FocusMode.all,
    this.name = '',
    this.age = 0,
  });

  UserProfile copyWith({
    AppLanguage? language, SpeechRate? speechRate,
    ResponseLength? responseLength, GPTVoice? gptVoice,
    Formality? formality, FocusMode? focusMode,
    String? name, int? age,
  }) {
    return UserProfile(
      language: language ?? this.language,
      speechRate: speechRate ?? this.speechRate,
      responseLength: responseLength ?? this.responseLength,
      gptVoice: gptVoice ?? this.gptVoice,
      formality: formality ?? this.formality,
      focusMode: focusMode ?? this.focusMode,
      name: name ?? this.name,
      age: age ?? this.age,
    );
  }

  Map<String, dynamic> toJson() => {
    'language': language.name, 'speechRate': speechRate.name,
    'responseLength': responseLength.name, 'gptVoice': gptVoice.name,
    'formality': formality.name, 'focusMode': focusMode.name,
    'name': name, 'age': age,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      language: AppLanguage.values.firstWhere((e) => e.name == json['language'], orElse: () => AppLanguage.kazakh),
      speechRate: SpeechRate.values.firstWhere((e) => e.name == json['speechRate'], orElse: () => SpeechRate.normal),
      responseLength: ResponseLength.values.firstWhere((e) => e.name == json['responseLength'], orElse: () => ResponseLength.short),
      gptVoice: GPTVoice.values.firstWhere((e) => e.name == json['gptVoice'], orElse: () => GPTVoice.coral),
      formality: Formality.values.firstWhere((e) => e.name == json['formality'], orElse: () => Formality.formal),
      focusMode: FocusMode.values.firstWhere((e) => e.name == json['focusMode'], orElse: () => FocusMode.all),
      name: json['name'] ?? '', age: json['age'] ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is UserProfile &&
          language == other.language && speechRate == other.speechRate &&
          responseLength == other.responseLength && gptVoice == other.gptVoice &&
          formality == other.formality && focusMode == other.focusMode &&
          name == other.name && age == other.age;

  @override
  int get hashCode => Object.hash(language, speechRate, responseLength, gptVoice, formality, focusMode, name, age);
}
