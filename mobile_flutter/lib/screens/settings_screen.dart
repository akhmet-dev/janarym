import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/user_profile.dart';
import '../providers/onboarding_provider.dart';
import '../providers/assistant_provider.dart';
import '../services/tts_service.dart';
import '../l10n/app_text.dart';
import '../widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TTSService _ttsService = TTSService();
  late TextEditingController _apiKeyController;
  bool _obscureApiKey = true;

  @override
  void initState() {
    super.initState();
    final onboarding = Provider.of<OnboardingProvider>(context, listen: false);
    _apiKeyController = TextEditingController(text: onboarding.customOpenAIKey);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _ttsService.dispose();
    super.dispose();
  }

  void _speakPreview(String text, AppLanguage lang) {
    context.read<AssistantProvider>().speakText(text);
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final profile = onboarding.profile;
    final lang = onboarding.currentLanguage;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              // --- Header ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.08),
                          border: Border.all(color: Colors.white.withOpacity(0.15)),
                        ),
                        child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        AppText.pick('Баптаулар', 'Настройки', en: 'Settings', language: lang),
                        style: AppTheme.heading2,
                      ),
                    ),
                  ],
                ),
              ),

              // --- Content ---
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- Language Section ---
                      _buildSectionTitle(
                        AppText.pick('Интерфейс тілі', 'Язык интерфейса', en: 'Interface Language', language: lang),
                        Icons.translate,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: AppLanguage.values.map((l) {
                          final isSelected = profile.language == l;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: GestureDetector(
                                onTap: () {
                                  onboarding.updateLanguage(l);
                                  final previewText = l == AppLanguage.kazakh
                                      ? 'Интерфейс тілі қазақшаға өзгертілді'
                                      : (l == AppLanguage.russian
                                          ? 'Язык интерфейса изменен на русский'
                                          : 'Interface language changed to English');
                                  _speakPreview(previewText, l);
                                },
                                child: Container(
                                  height: 52,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                                    color: isSelected ? AppTheme.primary.withOpacity(0.2) : Colors.white.withOpacity(0.05),
                                    border: Border.all(
                                      color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.1),
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    l.displayName,
                                    style: AppTheme.button.copyWith(
                                      color: isSelected ? AppTheme.primary : Colors.white,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 28),

                      // --- Voice Selection ---
                      _buildSectionTitle(
                        AppText.pick('Ассистент дауысы', 'Голос ассистента', en: 'Assistant Voice', language: lang),
                        Icons.record_voice_over,
                      ),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: GPTVoice.values.length,
                        itemBuilder: (context, index) {
                          final voice = GPTVoice.values[index];
                          final isSelected = profile.gptVoice == voice;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GestureDetector(
                              onTap: () {
                                final updatedProfile = profile.copyWith(gptVoice: voice);
                                onboarding.updateProfile(updatedProfile);
                                _speakPreview(voice.announcement(lang), lang);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                                  color: isSelected ? AppTheme.primary.withOpacity(0.15) : Colors.white.withOpacity(0.04),
                                  border: Border.all(
                                    color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.08),
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                                      color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.5),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        voice.displayName(lang),
                                        style: AppTheme.body.copyWith(
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                          color: isSelected ? AppTheme.primary : Colors.white,
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(Icons.volume_up, color: AppTheme.primary, size: 20),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 28),

                      // --- Speech Rate Slider ---
                      _buildSectionTitle(
                        AppText.pick('Сөйлеу жылдамдығы', 'Скорость речи', en: 'Speech Rate', language: lang),
                        Icons.speed,
                      ),
                      const SizedBox(height: 12),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: SpeechRate.values.map((rate) {
                                final isSelected = profile.speechRate == rate;
                                return GestureDetector(
                                  onTap: () {
                                    final updatedProfile = profile.copyWith(speechRate: rate);
                                    onboarding.updateProfile(updatedProfile);
                                    
                                    String previewText = '';
                                    if (lang == AppLanguage.kazakh) {
                                      switch (rate) {
                                        case SpeechRate.slow: previewText = 'Сөйлеу жылдамдығы баяу болып орнатылды'; break;
                                        case SpeechRate.normal: previewText = 'Сөйлеу жылдамдығы қалыпты болып орнатылды'; break;
                                        case SpeechRate.fast: previewText = 'Сөйлеу жылдамдығы жылдам болып орнатылды'; break;
                                      }
                                    } else if (lang == AppLanguage.russian) {
                                      switch (rate) {
                                        case SpeechRate.slow: previewText = 'Скорость речи установлена как медленная'; break;
                                        case SpeechRate.normal: previewText = 'Скорость речи установлена как нормальная'; break;
                                        case SpeechRate.fast: previewText = 'Скорость речи установлена как быстрая'; break;
                                      }
                                    } else {
                                      switch (rate) {
                                        case SpeechRate.slow: previewText = 'Speech rate set to slow'; break;
                                        case SpeechRate.normal: previewText = 'Speech rate set to normal'; break;
                                        case SpeechRate.fast: previewText = 'Speech rate set to fast'; break;
                                      }
                                    }
                                    _speakPreview(previewText, lang);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppTheme.primary.withOpacity(0.2) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                      border: Border.all(
                                        color: isSelected ? AppTheme.primary : Colors.transparent,
                                      ),
                                    ),
                                    child: Text(
                                      rate.display(lang),
                                      style: AppTheme.bodySmall.copyWith(
                                        color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.7),
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // --- Response Length ---
                      _buildSectionTitle(
                        AppText.pick('Жауап көлемі', 'Детализация ответов', en: 'Response Length', language: lang),
                        Icons.comment,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: ResponseLength.values.map((length) {
                          final isSelected = profile.responseLength == length;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: GestureDetector(
                                onTap: () {
                                  final updatedProfile = profile.copyWith(responseLength: length);
                                  onboarding.updateProfile(updatedProfile);
                                  
                                  String previewText = '';
                                  if (lang == AppLanguage.kazakh) {
                                    switch (length) {
                                      case ResponseLength.short: previewText = 'Жауап көлемі қысқа болып орнатылды'; break;
                                      case ResponseLength.medium: previewText = 'Жауап көлемі орташа болып орнатылды'; break;
                                      case ResponseLength.long: previewText = 'Жауап көлемі толық болып орнатылды'; break;
                                    }
                                  } else if (lang == AppLanguage.russian) {
                                    switch (length) {
                                      case ResponseLength.short: previewText = 'Установлен короткий размер ответа'; break;
                                      case ResponseLength.medium: previewText = 'Установлен средний размер ответа'; break;
                                      case ResponseLength.long: previewText = 'Установлен подробный размер ответа'; break;
                                    }
                                  } else {
                                    switch (length) {
                                      case ResponseLength.short: previewText = 'Response length set to short'; break;
                                      case ResponseLength.medium: previewText = 'Response length set to medium'; break;
                                      case ResponseLength.long: previewText = 'Response length set to detailed'; break;
                                    }
                                  }
                                  _speakPreview(previewText, lang);
                                },
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                    color: isSelected ? AppTheme.primary.withOpacity(0.15) : Colors.white.withOpacity(0.04),
                                    border: Border.all(
                                      color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.08),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    length.display(lang),
                                    style: AppTheme.bodySmall.copyWith(
                                      color: isSelected ? AppTheme.primary : Colors.white,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 28),

                      // --- Formality ---
                      _buildSectionTitle(
                        AppText.pick('Сөйлеу мәнері', 'Стиль общения', en: 'Speech Formality', language: lang),
                        Icons.sentiment_satisfied_alt,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: Formality.values.map((form) {
                          final isSelected = profile.formality == form;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: GestureDetector(
                                onTap: () {
                                  final updatedProfile = profile.copyWith(formality: form);
                                  onboarding.updateProfile(updatedProfile);
                                  
                                  String previewText = '';
                                  if (lang == AppLanguage.kazakh) {
                                    switch (form) {
                                      case Formality.formal: previewText = 'Сөйлеу мәнері сыпайы болып таңдалды'; break;
                                      case Formality.informal: previewText = 'Сөйлеу мәнері қарапайым болып таңдалды'; break;
                                    }
                                  } else if (lang == AppLanguage.russian) {
                                    switch (form) {
                                      case Formality.formal: previewText = 'Выбран официальный стиль общения'; break;
                                      case Formality.informal: previewText = 'Выбран дружеский стиль общения'; break;
                                    }
                                  } else {
                                    switch (form) {
                                      case Formality.formal: previewText = 'Formal communication style selected'; break;
                                      case Formality.informal: previewText = 'Informal communication style selected'; break;
                                    }
                                  }
                                  _speakPreview(previewText, lang);
                                },
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                    color: isSelected ? AppTheme.primary.withOpacity(0.15) : Colors.white.withOpacity(0.04),
                                    border: Border.all(
                                      color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.08),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    form.display(lang),
                                    style: AppTheme.bodySmall.copyWith(
                                      color: isSelected ? AppTheme.primary : Colors.white,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 28),

                      // --- Focus Mode ---
                      _buildSectionTitle(
                        AppText.pick('Фокус режимі', 'Режим фокуса', en: 'Focus Mode', language: lang),
                        Icons.filter_center_focus,
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 2.8,
                        ),
                        itemCount: FocusMode.values.length,
                        itemBuilder: (context, index) {
                          final mode = FocusMode.values[index];
                          final isSelected = profile.focusMode == mode;
                          return GestureDetector(
                            onTap: () {
                              final updatedProfile = profile.copyWith(focusMode: mode);
                              onboarding.updateProfile(updatedProfile);
                              _speakPreview(mode.announcementText(lang), lang);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                color: isSelected ? AppTheme.primary.withOpacity(0.15) : Colors.white.withOpacity(0.04),
                                border: Border.all(
                                  color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.08),
                                ),
                              ),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                mode.announcementText(lang).split(' режимі').first.split(' режим').first,
                                style: AppTheme.bodySmall.copyWith(
                                  color: isSelected ? AppTheme.primary : Colors.white,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 28),

                      // --- OpenAI API Key ---
                      _buildSectionTitle(
                        AppText.pick('OpenAI API Кіл', 'OpenAI API Ключ', en: 'OpenAI API Key', language: lang),
                        Icons.vpn_key,
                      ),
                      const SizedBox(height: 12),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppText.pick(
                                'Жеке OpenAI API кілтін осы жерге енгізіңіз. Ол тек құрылғыңызда сақталады.',
                                'Введите ваш личный API ключ OpenAI. Он сохраняется только на вашем устройстве.',
                                en: 'Enter your personal OpenAI API key here. It will be saved securely on your device only.',
                                language: lang,
                              ),
                              style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _apiKeyController,
                              style: const TextStyle(color: Colors.white, fontSize: 15),
                              obscureText: _obscureApiKey,
                              onChanged: (val) {
                                onboarding.updateCustomOpenAIKey(val);
                              },
                              decoration: InputDecoration(
                                hintText: 'sk-...',
                                hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.05),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                  borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                  borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                                  borderSide: const BorderSide(color: AppTheme.primary),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureApiKey ? Icons.visibility_off : Icons.visibility,
                                    color: Colors.white.withOpacity(0.5),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscureApiKey = !_obscureApiKey;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primary, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: AppTheme.heading3.copyWith(fontSize: 18),
        ),
      ],
    );
  }
}
