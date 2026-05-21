import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_theme.dart';
import '../models/user_profile.dart';
import '../providers/onboarding_provider.dart';
import '../providers/assistant_provider.dart';
import '../services/tts_service.dart';
import '../l10n/app_text.dart';
import '../widgets/glass_card.dart';

class MedCardScreen extends StatefulWidget {
  const MedCardScreen({super.key});

  @override
  State<MedCardScreen> createState() => _MedCardScreenState();
}

class _MedCardScreenState extends State<MedCardScreen> {
  final TTSService _ttsService = TTSService();

  bool _isEditing = false;
  bool _isLoading = true;

  // Form Controllers
  final _bloodController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _illnessesController = TextEditingController();
  final _contactNameController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMedData();
  }

  @override
  void dispose() {
    _ttsService.dispose();
    _bloodController.dispose();
    _allergiesController.dispose();
    _illnessesController.dispose();
    _contactNameController.dispose();
    _contactPhoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadMedData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bloodController.text = prefs.getString('med_blood') ?? '';
      _allergiesController.text = prefs.getString('med_allergies') ?? '';
      _illnessesController.text = prefs.getString('med_illnesses') ?? '';
      _contactNameController.text = prefs.getString('med_contact_name') ?? '';
      _contactPhoneController.text = prefs.getString('med_contact_phone') ?? '';
      _addressController.text = prefs.getString('med_address') ?? '';
      _isLoading = false;
    });
  }

  Future<void> _saveMedData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('med_blood', _bloodController.text.trim());
    await prefs.setString('med_allergies', _allergiesController.text.trim());
    await prefs.setString('med_illnesses', _illnessesController.text.trim());
    await prefs.setString('med_contact_name', _contactNameController.text.trim());
    await prefs.setString('med_contact_phone', _contactPhoneController.text.trim());
    await prefs.setString('med_address', _addressController.text.trim());

    _isEditing = false;
    setState(() {});

    if (!mounted) return;

    final lang = OnboardingProvider.shared.currentLanguage;
    final savedText = AppText.pick(
      'Медициналық карта сақталды',
      'Медицинская карта сохранена',
      en: 'Medical card saved successfully',
      language: lang,
    );
    context.read<AssistantProvider>().speakText(savedText);
  }

  String _formatPhoneForTTS(String phone) {
    // Spacing out digits makes TTS read it digit-by-digit naturally rather than as a large number
    return phone.replaceAll(RegExp(r'\s+'), '').split('').join(' ');
  }

  void _readAloud() {
    final lang = OnboardingProvider.shared.currentLanguage;
    
    String bloodSpoken = '';
    if (_bloodController.text.isNotEmpty) {
      String bloodVal = _bloodController.text.trim();
      // Normalize blood signs for natural speech
      if (lang == AppLanguage.kazakh) {
        bloodVal = bloodVal.replaceAll('+', ' оң').replaceAll('-', ' теріс');
        bloodSpoken = 'Қан тобы: $bloodVal. ';
      } else if (lang == AppLanguage.russian) {
        bloodVal = bloodVal.replaceAll('+', ' положительная').replaceAll('-', ' отрицательная');
        bloodSpoken = 'Группа крови: $bloodVal. ';
      } else {
        bloodVal = bloodVal.replaceAll('+', ' positive').replaceAll('-', ' negative');
        bloodSpoken = 'Blood type is $bloodVal. ';
      }
    }

    String allergySpoken = '';
    if (_allergiesController.text.isNotEmpty) {
      allergySpoken = lang == AppLanguage.kazakh
          ? 'Аллергиялары: ${_allergiesController.text}. '
          : lang == AppLanguage.russian
              ? 'Аллергии: ${_allergiesController.text}. '
              : 'Allergies: ${_allergiesController.text}. ';
    } else {
      allergySpoken = lang == AppLanguage.kazakh
          ? 'Аллергиялары жоқ. '
          : lang == AppLanguage.russian
              ? 'Аллергий нет. '
              : 'No allergies. ';
    }

    String illnessSpoken = '';
    if (_illnessesController.text.isNotEmpty) {
      illnessSpoken = lang == AppLanguage.kazakh
          ? 'Созылмалы аурулары: ${_illnessesController.text}. '
          : lang == AppLanguage.russian
              ? 'Хронические заболевания: ${_illnessesController.text}. '
              : 'Chronic illnesses: ${_illnessesController.text}. ';
    }

    String contactSpoken = '';
    if (_contactPhoneController.text.isNotEmpty) {
      final name = _contactNameController.text.trim();
      final spacedPhone = _formatPhoneForTTS(_contactPhoneController.text.trim());
      if (lang == AppLanguage.kazakh) {
        contactSpoken = name.isNotEmpty
            ? 'Шұғыл жағдайда байланыс тұлғасы - $name, оның телефон нөмірі: $spacedPhone. '
            : 'Шұғыл байланыс телефоны: $spacedPhone. ';
      } else if (lang == AppLanguage.russian) {
        contactSpoken = name.isNotEmpty
            ? 'Для экстренной связи обращаться к лицу по имени $name, номер телефона: $spacedPhone. '
            : 'Телефон для экстренной связи: $spacedPhone. ';
      } else {
        contactSpoken = name.isNotEmpty
            ? 'For emergency contact, please reach out to $name at phone number: $spacedPhone. '
            : 'Emergency contact phone number is: $spacedPhone. ';
      }
    }

    String addressSpoken = '';
    if (_addressController.text.isNotEmpty) {
      addressSpoken = lang == AppLanguage.kazakh
          ? 'Тұрғылықты мекенжайы: ${_addressController.text}.'
          : lang == AppLanguage.russian
              ? 'Адрес проживания: ${_addressController.text}.'
              : 'Home address is: ${_addressController.text}.';
    }

    final fullText = '$bloodSpoken$allergySpoken$illnessSpoken$contactSpoken$addressSpoken'.trim();
    final speakText = fullText.isNotEmpty
        ? fullText
        : AppText.pick(
            'Медициналық карта бос. Мәліметтерді енгізіңіз.',
            'Медицинская карта пуста. Пожалуйста, заполните её.',
            en: 'Medical card is empty. Please fill in the details.',
            language: lang,
          );

    context.read<AssistantProvider>().speakText(speakText);
  }

  Future<void> _callEmergencyContact() async {
    final phone = _contactPhoneController.text.replaceAll(RegExp(r'\s+'), '');
    if (phone.isEmpty) {
      final lang = OnboardingProvider.shared.currentLanguage;
      context.read<AssistantProvider>().speakText(
        AppText.pick('Байланыс нөмірі енгізілмеген', 'Контактный номер не указан', en: 'Contact phone not specified', language: lang),
      );
      return;
    }
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      debugPrint('Could not launch phone: tel:$phone');
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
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
                        AppText.pick('Медициналық карта', 'Медицинская карта', en: 'Medical Card', language: lang),
                        style: AppTheme.heading2,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (_isEditing) {
                          _saveMedData();
                        } else {
                          setState(() => _isEditing = true);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: _isEditing ? AppTheme.primary.withOpacity(0.2) : Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _isEditing ? AppTheme.primary : Colors.white.withOpacity(0.15),
                          ),
                        ),
                        child: Text(
                          _isEditing
                              ? AppText.pick('Сақтау', 'Сохранить', en: 'Save', language: lang)
                              : AppText.pick('Өзгерту', 'Изменить', en: 'Edit', language: lang),
                          style: AppTheme.label.copyWith(
                            color: _isEditing ? AppTheme.primary : Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // --- Content ---
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // Emergency Status Header Banner
                            _buildEmergencyHeaderBanner(lang),
                            const SizedBox(height: 20),

                            if (!_isEditing) ...[
                              // View mode details
                              _buildInfoCard(
                                title: AppText.pick('Қан тобы', 'Группа крови', en: 'Blood Type', language: lang),
                                value: _bloodController.text,
                                icon: Icons.bloodtype,
                                iconColor: Colors.redAccent,
                                placeholder: AppText.pick('Көрсетілмеген', 'Не указана', en: 'Not specified', language: lang),
                              ),
                              const SizedBox(height: 12),
                              _buildInfoCard(
                                title: AppText.pick('Аллергиялар', 'Аллергии', en: 'Allergies', language: lang),
                                value: _allergiesController.text,
                                icon: Icons.warning_amber_rounded,
                                iconColor: Colors.orangeAccent,
                                placeholder: AppText.pick('Жоқ / Көрсетілмеген', 'Нет / Не указано', en: 'None / Not specified', language: lang),
                              ),
                              const SizedBox(height: 12),
                              _buildInfoCard(
                                title: AppText.pick('Созылмалы аурулар', 'Хронические заболевания', en: 'Chronic Illnesses', language: lang),
                                value: _illnessesController.text,
                                icon: Icons.healing,
                                iconColor: Colors.blueAccent,
                                placeholder: AppText.pick('Жоқ / Көрсетілмеген', 'Нет / Не указано', en: 'None / Not specified', language: lang),
                              ),
                              const SizedBox(height: 12),
                              _buildInfoCard(
                                title: AppText.pick('Шұғыл хабарласатын адам', 'Контактное лицо (SOS)', en: 'Emergency Contact Person', language: lang),
                                value: _contactNameController.text.isNotEmpty
                                    ? '${_contactNameController.text} (${_contactPhoneController.text})'
                                    : _contactPhoneController.text,
                                icon: Icons.contact_phone,
                                iconColor: AppTheme.primary,
                                placeholder: AppText.pick('Қосылмаған', 'Не привязан', en: 'Not connected', language: lang),
                              ),
                              const SizedBox(height: 12),
                              _buildInfoCard(
                                title: AppText.pick('Мекенжай', 'Адрес проживания', en: 'Home Address', language: lang),
                                value: _addressController.text,
                                icon: Icons.home,
                                iconColor: Colors.purpleAccent,
                                placeholder: AppText.pick('Көрсетілмеген', 'Не указан', en: 'Not specified', language: lang),
                              ),
                              const SizedBox(height: 32),

                              // Audio & Action Buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _readAloud,
                                      icon: const Icon(Icons.volume_up, color: Colors.black),
                                      label: Text(
                                        AppText.pick('Дауыспен оқу', 'Прочитать вслух', en: 'Read Aloud', language: lang),
                                        style: AppTheme.button.copyWith(color: Colors.black),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _callEmergencyContact,
                                      icon: const Icon(Icons.phone, color: AppTheme.primary),
                                      label: Text(
                                        AppText.pick('Қоңырау шалу', 'Позвонить близким', en: 'Call Emergency Contact', language: lang),
                                        style: AppTheme.button.copyWith(color: AppTheme.primary),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        side: const BorderSide(color: AppTheme.primary, width: 1.5),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              // Edit Mode Inputs
                              _buildEditField(
                                label: AppText.pick('Қан тобы', 'Группа крови', en: 'Blood Type', language: lang),
                                controller: _bloodController,
                                icon: Icons.bloodtype,
                              ),
                              const SizedBox(height: 16),
                              _buildEditField(
                                label: AppText.pick('Аллергиялар', 'Аллергии', en: 'Allergies', language: lang),
                                controller: _allergiesController,
                                icon: Icons.warning_amber_rounded,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 16),
                              _buildEditField(
                                label: AppText.pick('Созылмалы аурулар', 'Хронические заболевания', en: 'Chronic Illnesses', language: lang),
                                controller: _illnessesController,
                                icon: Icons.healing,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 16),
                              _buildEditField(
                                label: AppText.pick('Шұғыл хабарласатын адам есімі', 'Имя контактного лица (SOS)', en: 'Emergency Contact Name', language: lang),
                                controller: _contactNameController,
                                icon: Icons.person_outline,
                              ),
                              const SizedBox(height: 16),
                              _buildEditField(
                                label: AppText.pick('Шұғыл байланыс телефоны', 'Экстренный номер телефона', en: 'Emergency Contact Phone', language: lang),
                                controller: _contactPhoneController,
                                icon: Icons.phone_android,
                                keyboardType: TextInputType.phone,
                              ),
                              const SizedBox(height: 16),
                              _buildEditField(
                                label: AppText.pick('Мекенжай', 'Адрес проживания', en: 'Home Address', language: lang),
                                controller: _addressController,
                                icon: Icons.home_outlined,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 32),
                            ],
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

  Widget _buildEmergencyHeaderBanner(AppLanguage lang) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.error.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: AppTheme.error.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info, color: AppTheme.error, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppText.pick(
                'Бұл мәліметтер төтенше жағдайда жәрдем берушілерге көмектесуге арналған.',
                'Эти данные помогут спасателям и врачам в случае экстренной ситуации.',
                en: 'This emergency data is for helpers or responders in case of critical situations.',
                language: lang,
              ),
              style: AppTheme.bodySmall.copyWith(color: Colors.redAccent, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required String placeholder,
  }) {
    final displayValue = value.isEmpty ? placeholder : value;
    final isPlaceholder = value.isEmpty;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withOpacity(0.12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.caption.copyWith(color: AppTheme.textTertiary, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  displayValue,
                  style: AppTheme.body.copyWith(
                    color: isPlaceholder ? AppTheme.textDisabled : AppTheme.textPrimary,
                    fontWeight: isPlaceholder ? FontWeight.normal : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.caption.copyWith(color: AppTheme.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            color: Colors.white.withOpacity(0.05),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            style: AppTheme.body,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: AppTheme.textTertiary, size: 20),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}
