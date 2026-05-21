# 📱 Janarym — Flutter Mobile Application

Нашар көретін адамдарға арналған дауыстық AI-ассистенттің кросс-платформа мобильді қосымшасы.  
**Android** және **iOS** платформаларында жұмыс істейді.

---

## 📂 Код құрылымы / Структура кода

```
lib/
├── main.dart                    # Кіру нүктесі, Firebase init, Provider setup
├── firebase_options.dart        # Firebase конфигурациясы
│
├── core/                        # Жүйелік модульдер
│   ├── app_config.dart          # API кілттері, модель атаулары, system prompt
│   ├── app_theme.dart           # Қара тақырып, түстер, стильдер (Glassmorphism)
│   ├── janarym_voice.dart       # AI тұлғасы — амандасу, қоштасу, қалу фразалары
│   └── voice_commands.dart      # Дауыстық командаларды өңдеу (3 тілде)
│
├── models/                      # Деректер модельдері
│   ├── app_user.dart            # AppUser — рөлдер (parent, child, mentor, member)
│   ├── assistant_mode.dart      # AssistantMode (idle/recording/processing/speaking)
│   ├── user_profile.dart        # UserProfile — тіл, дауыс, жылдамдық баптаулары
│   └── subscription_tier.dart   # Жазылым деңгейлері (free/premium/vip)
│
├── providers/                   # State management (Provider)
│   ├── auth_provider.dart       # Firebase Auth — кіру, тіркелу, рөлдер
│   ├── onboarding_provider.dart # Тіл таңдау, алғашқы баптау
│   └── assistant_provider.dart  # Негізгі AI логикасы: камера, STT, TTS, GPT
│
├── screens/                     # Экрандар
│   ├── splash_screen.dart       # Іске қосу экраны
│   ├── onboarding_screen.dart   # Алғашқы рет ашқандағы нұсқаулық
│   ├── login_screen.dart        # Кіру / Тіркелу (Firebase Auth)
│   ├── permissions_screen.dart  # Камера, микрофон рұқсаттарын сұрау
│   ├── root_screen.dart         # Роутинг (рөлге байланысты экранды таңдау)
│   ├── main_screen.dart         # ⭐ Негізгі экран — камера + AI ассистент
│   ├── settings_screen.dart     # Баптаулар мәзірі
│   ├── medcard_screen.dart      # Медициналық карта
│   └── parent_dashboard_screen.dart # Ата-ана бақылау панелі
│
├── services/                    # Сыртқы сервистер
│   ├── openai_service.dart      # OpenAI API (GPT-4o-mini, Whisper, TTS-1)
│   ├── tts_service.dart         # Fallback TTS (flutter_tts)
│   └── network_monitor.dart     # Интернет байланысын тексеру
│
├── widgets/                     # UI компоненттері
│   ├── glass_card.dart          # Glassmorphism карточка
│   ├── modes_menu.dart          # AI режимдерін таңдау мәзірі
│   ├── pulsing_dot.dart         # Тыңдау индикаторы (пульсирующий)
│   └── status_pill.dart         # Күй көрсеткіші (Дайын/Тыңдап жатырмын/...)
│
└── l10n/                        # Локализация
    └── app_text.dart            # 3 тілді мәтіндер (қазақша, орысша, ағылшынша)
```

---

## 🔑 Негізгі файлдар мен мүмкіндіктер

### `assistant_provider.dart` — Негізгі AI логикасы
Бүкіл ассистенттің «миы» осы файлда:
- Камераны инициализациялау және кадр алу
- Микрофонды қосу → аудио жазу → OpenAI Whisper-ге жіберу (STT)
- GPT-4o-mini-ге мәтін + сурет (base64) жіберу → жауап алу
- OpenAI TTS-1 арқылы жауапты дауысқа айналдыру → ойнату
- Дауыстық командаларды өңдеу (баптаулар аш, медкарта, SOS, т.б.)
- Бала орнын бақылау (Firestore-ға жазу)

### `openai_service.dart` — OpenAI API клиенті
- `transcribe()` — Аудио файлды мәтінге аудару (Whisper API)
- `chat()` — GPT-4o-mini Vision — мәтін + сурет арқылы сұхбат
- `textToSpeech()` — Мәтінді дауысқа айналдыру (TTS-1 API)

### `app_config.dart` — Конфигурация
- OpenAI API Key
- Модель атаулары: `gpt-4o-mini`, `whisper-1`, `tts-1`
- System prompt — ассистенттің мінез-құлық ережелері
- Жазылым параметрлері

### `user_profile.dart` — Пайдаланушы баптаулары
- **7 GPT дауысы:** Coral (әйел), Ash (ер), Sage, Verse, Ballad, Ember, Jupiter
- **Дыбыс жылдамдығы:** Баяу / Қалыпты / Жылдам
- **Жауап көлемі:** Қысқа / Орташа / Толық
- **Сөйлеу мәнері:** Ресми / Бейресми
- **Тіл:** Қазақша / Орысша / Ағылшынша

---

## 🚀 Іске қосу / Запуск

### Алғышарттар
- Flutter SDK 3.5+
- Android Studio немесе VS Code
- Android құрылғы/эмулятор немесе iOS симулятор

### Орнату

```bash
cd mobile_flutter

# Тәуелділіктерді жүктеу
flutter pub get

# Құрылғыны тексеру
flutter devices

# Іске қосу
flutter run
```

### APK жинақтау

```bash
# Release APK
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk

# Debug APK
flutter build apk --debug
```

---

## 🔐 Firebase баптауы

Бағдарлама Firebase-ді келесі мақсаттарда пайдаланады:

| Сервис | Мақсаты |
|--------|---------|
| **Firebase Auth** | Email/password тіркелу және кіру |
| **Cloud Firestore** | Пайдаланушы деректері, медкарта, белсенділік журналы |
| **Firebase Storage** | Суреттер мен файлдарды сақтау |

Firebase конфигурациясы: `lib/firebase_options.dart`

---

## 📋 Тәуелділіктер / Dependencies

| Пакет | Мақсаты |
|-------|---------|
| `firebase_core` | Firebase инициализациясы |
| `firebase_auth` | Аутентификация |
| `cloud_firestore` | NoSQL деректер қоры |
| `firebase_storage` | Файл сақтау |
| `camera` | Камерамен жұмыс |
| `record` | Аудио жазу |
| `audioplayers` | Аудио ойнату |
| `speech_to_text` | Локалды STT |
| `flutter_tts` | Fallback TTS |
| `http` / `dio` | HTTP сұраныстар |
| `provider` | State management |
| `shared_preferences` | Жергілікті деректер |
| `geolocator` / `geocoding` | GPS орынды анықтау |
| `permission_handler` | Рұқсаттар |
| `flutter_blue_plus` | Bluetooth (ESP32) |
| `vibration` | Тактильді кері байланыс |
| `connectivity_plus` | Интернет тексеру |
| `battery_plus` | Батарея деңгейі |
| `url_launcher` | Сыртқы сілтемелер |

---

## 📝 Ескертулер

- Симуляторда камера мен микрофон толық жұмыс істемейді — **нағыз құрылғыда** тестілеңіз
- OpenAI API үшін тұрақты интернет байланысы қажет
- API кілті `app_config.dart` ішінде — production-да `.env` арқылы басқарыңыз
