import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/app_theme.dart';
import '../l10n/app_text.dart';
import '../providers/onboarding_provider.dart';

class PermissionsScreen extends StatefulWidget {
  final VoidCallback onAllGranted;

  const PermissionsScreen({super.key, required this.onAllGranted});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _cameraGranted = false;
  bool _micGranted = false;
  bool _speechGranted = false;
  bool _locationGranted = false;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    _cameraGranted = await Permission.camera.isGranted;
    _micGranted = await Permission.microphone.isGranted;
    // On Android, Speech Recognition permission is not needed/supported in the same way as iOS.
    _speechGranted = Platform.isIOS ? await Permission.speech.isGranted : true;
    _locationGranted = await Permission.location.isGranted;
    _isChecking = false;
    if (mounted) {
      setState(() {});
    }
    _checkAllGranted();
  }

  bool get _allRequiredGranted {
    if (Platform.isIOS) {
      return _cameraGranted && _micGranted && _speechGranted;
    } else {
      return _cameraGranted && _micGranted;
    }
  }

  void _checkAllGranted() {
    if (_allRequiredGranted) {
      widget.onAllGranted();
    }
  }

  Future<void> _requestPermission(Permission permission) async {
    final status = await permission.request();
    final lang = OnboardingProvider.shared.currentLanguage;

    if (status.isGranted || status.isLimited) {
      switch (permission) {
        case Permission.camera:
          _cameraGranted = true;
          break;
        case Permission.microphone:
          _micGranted = true;
          break;
        case Permission.speech:
          _speechGranted = true;
          break;
        case Permission.location:
          _locationGranted = true;
          break;
        default:
          break;
      }
      if (mounted) {
        setState(() {});
      }
      _checkAllGranted();
    } else {
      // If permission is denied or permanently denied
      switch (permission) {
        case Permission.camera:
          _cameraGranted = false;
          break;
        case Permission.microphone:
          _micGranted = false;
          break;
        case Permission.speech:
          if (Platform.isIOS) _speechGranted = false;
          break;
        case Permission.location:
          _locationGranted = false;
          break;
        default:
          break;
      }
      if (mounted) {
        setState(() {});
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.overlay.withOpacity(0.9),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMedium)),
            content: Text(
              AppText.pick(
                'Рұқсат берілмеді. Оны параметрлерден қосыңыз.',
                'Разрешение отклонено. Пожалуйста, включите его в настройках.',
                en: 'Permission denied. Please enable it in settings.',
                language: lang,
              ),
              style: AppTheme.bodySmall.copyWith(color: Colors.white),
            ),
            action: SnackBarAction(
              label: AppText.pick('Параметрлер', 'Настройки', en: 'Settings', language: lang),
              textColor: AppTheme.primary,
              onPressed: () => openAppSettings(),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = OnboardingProvider.shared.currentLanguage;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          child: _isChecking
              ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
              : Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 16),
                        Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.primary.withOpacity(0.1),
                        ),
                        child: const Icon(Icons.security, color: AppTheme.primary, size: 32),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        AppText.pick('Рұқсаттар', 'Разрешения', en: 'Permissions', language: lang),
                        style: AppTheme.heading2,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppText.pick(
                          'Жанарым жұмыс істеу үшін келесі рұқсаттар қажет',
                          'Жанарым нужны следующие разрешения для работы',
                          en: 'Janarym needs the following permissions to work',
                          language: lang,
                        ),
                        style: AppTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      _buildPermissionRow(
                        icon: Icons.camera_alt,
                        title: AppText.pick('Камера', 'Камера', en: 'Camera', language: lang),
                        subtitle: AppText.pick('Қоршаған ортаны көру', 'Видеть окружение', en: 'See the surroundings', language: lang),
                        granted: _cameraGranted,
                        onTap: () => _requestPermission(Permission.camera),
                      ),
                      const SizedBox(height: 12),
                      _buildPermissionRow(
                        icon: Icons.mic,
                        title: AppText.pick('Микрофон', 'Микрофон', en: 'Microphone', language: lang),
                        subtitle: AppText.pick('Дауыс командалары', 'Голосовые команды', en: 'Voice commands', language: lang),
                        granted: _micGranted,
                        onTap: () => _requestPermission(Permission.microphone),
                      ),
                      if (Platform.isIOS) ...[
                        const SizedBox(height: 12),
                        _buildPermissionRow(
                          icon: Icons.record_voice_over,
                          title: AppText.pick('Сөйлеуді тану', 'Распознавание речи', en: 'Speech recognition', language: lang),
                          subtitle: AppText.pick('Сұрақтарды тыңдау', 'Слушать вопросы', en: 'Listen to questions', language: lang),
                          granted: _speechGranted,
                          onTap: () => _requestPermission(Permission.speech),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildPermissionRow(
                        icon: Icons.location_on,
                        title: AppText.pick('Орналасу', 'Геолокация', en: 'Location', language: lang),
                        subtitle: AppText.pick('Навигация мен қауіпсіздік', 'Навигация и безопасность', en: 'Navigation and safety', language: lang),
                        granted: _locationGranted,
                        onTap: () => _requestPermission(Permission.location),
                      ),

                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _allRequiredGranted
                              ? widget.onAllGranted
                              : null,
                          child: Text(
                            AppText.pick('Жалғастыру', 'Продолжить', en: 'Continue', language: lang),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ),
      ),
    );
  }

  Widget _buildPermissionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool granted,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: granted ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          color: granted ? AppTheme.primary.withOpacity(0.08) : AppTheme.overlayLight,
          border: Border.all(
            color: granted ? AppTheme.primary.withOpacity(0.3) : AppTheme.divider,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (granted ? AppTheme.primary : AppTheme.textTertiary).withOpacity(0.15),
              ),
              child: Icon(icon, color: granted ? AppTheme.primary : AppTheme.textTertiary, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTheme.body.copyWith(fontSize: 15)),
                  Text(subtitle, style: AppTheme.caption),
                ],
              ),
            ),
            Icon(
              granted ? Icons.check_circle : Icons.circle_outlined,
              color: granted ? AppTheme.primary : AppTheme.textDisabled,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
