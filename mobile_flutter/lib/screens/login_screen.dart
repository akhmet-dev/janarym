import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../l10n/app_text.dart';
import '../providers/onboarding_provider.dart';
import '../models/user_profile.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLogin = true;
  String? _localError;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final lang = OnboardingProvider.shared.currentLanguage;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.primary.withOpacity(0.15),
                      ),
                      child: const Icon(Icons.visibility, color: AppTheme.primary, size: 40),
                    ),
                    const SizedBox(height: 20),

                    Text('Жанарым', style: AppTheme.heading1),
                    const SizedBox(height: 8),
                    Text(
                      AppText.pick('Дауыстық AI ассистент', 'Голосовой AI ассистент', en: 'Voice AI Assistant', language: lang),
                      style: AppTheme.bodySmall,
                    ),
                    const SizedBox(height: 40),

                    // Name field (signup only)
                    if (!_isLogin)
                      _buildTextField(
                        controller: _nameController,
                        hint: AppText.pick('Атыңыз', 'Ваше имя', en: 'Your Name', language: lang),
                        icon: Icons.person_outline,
                      ),
                    if (!_isLogin) const SizedBox(height: 16),

                    // Email
                    _buildTextField(
                      controller: _emailController,
                      hint: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),

                    // Password
                    _buildTextField(
                      controller: _passwordController,
                      hint: AppText.pick('Құпия сөз', 'Пароль', en: 'Password', language: lang),
                      icon: Icons.lock_outline,
                      obscure: true,
                    ),
                    const SizedBox(height: 8),

                    // Error message
                    if (_localError != null || auth.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _localError ?? _getLocalizedAuthError(auth.errorCode, auth.errorMessage, lang) ?? '',
                          style: AppTheme.caption.copyWith(color: AppTheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Submit button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: auth.isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                          ),
                        ),
                        child: auth.isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                              )
                            : Text(
                                _isLogin
                                    ? AppText.pick('Кіру', 'Войти', en: 'Login', language: lang)
                                    : AppText.pick('Тіркелу', 'Регистрация', en: 'Sign Up', language: lang),
                                style: AppTheme.button.copyWith(color: Colors.black),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Toggle login/signup
                    TextButton(
                      onPressed: () => setState(() => _isLogin = !_isLogin),
                      child: Text(
                        _isLogin
                            ? AppText.pick('Аккаунт жоқ? Тіркелу', 'Нет аккаунта? Зарегистрироваться', en: "Don't have an account? Sign Up", language: lang)
                            : AppText.pick('Аккаунт бар? Кіру', 'Есть аккаунт? Войти', en: 'Already have an account? Sign In', language: lang),
                        style: AppTheme.bodySmall.copyWith(color: AppTheme.primary),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Guest/Offline entrance
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: auth.isLoading
                            ? null
                            : () => auth.enterAsGuest(isParent: false),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.primary, width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                          ),
                        ),
                        child: Text(
                          AppText.pick('Қонақ режимімен кіру', 'Войти как гость', en: 'Enter as Guest', language: lang),
                          style: AppTheme.button.copyWith(color: AppTheme.primary),
                        ),
                      ),
                    ),

                    if (!auth.isFirebaseAvailable)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cloud_off_rounded, color: AppTheme.textSecondary, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              AppText.pick(
                                'Желісіз режим белсенді',
                                'Включен автономный режим',
                                en: 'Offline mode active',
                                language: lang,
                              ),
                              style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        color: AppTheme.overlayLight,
        border: Border.all(color: AppTheme.divider),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        style: AppTheme.body,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppTheme.bodySmall.copyWith(color: AppTheme.textDisabled),
          prefixIcon: Icon(icon, color: AppTheme.textTertiary, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  String? _getLocalizedAuthError(String? errorCode, String? fallbackMessage, AppLanguage lang) {
    if (errorCode == null) return fallbackMessage;

    switch (errorCode) {
      case 'invalid-email':
        return AppText.pick(
          'Электрондық пошта пішімі дұрыс емес (мысалы: test@test.kz). Артық таңбаларды тексеріңіз.',
          'Неверный формат электронной почты (например: test@test.kz). Проверьте на лишние символы.',
          en: 'Malformed email address (e.g., test@test.kz). Please check for typos.',
          language: lang,
        );
      case 'user-disabled':
        return AppText.pick(
          'Бұл пайдаланушы аккаунты бұғатталған.',
          'Данный аккаунт пользователя заблокирован.',
          en: 'This user account has been disabled.',
          language: lang,
        );
      case 'user-not-found':
        return AppText.pick(
          'Бұл поштамен тіркелген пайдаланушы табылмады.',
          'Пользователь с таким email не найден.',
          en: 'No user found with this email.',
          language: lang,
        );
      case 'wrong-password':
        return AppText.pick(
          'Құпия сөз қате. Қайта тексеріп көріңіз.',
          'Неверный пароль. Пожалуйста, попробуйте еще раз.',
          en: 'Incorrect password. Please try again.',
          language: lang,
        );
      case 'email-already-in-use':
        return AppText.pick(
          'Бұл электрондық пошта бос емес, басқасын таңдаңыз немесе кіріңіз.',
          'Этот адрес электронной почты уже используется. Войдите или используйте другой.',
          en: 'This email address is already in use.',
          language: lang,
        );
      case 'weak-password':
        return AppText.pick(
          'Құпия сөз тым әлсіз (кемінде 6 таңба болуы керек).',
          'Пароль слишком слабый (должен быть не менее 6 символов).',
          en: 'Weak password (minimum 6 characters).',
          language: lang,
        );
      case 'invalid-credential':
        return AppText.pick(
          'Енгізілген пошта немесе құпия сөз қате немесе ескірген.',
          'Неверный email или пароль, либо учетные данные устарели.',
          en: 'Incorrect email or password, or credentials have expired.',
          language: lang,
        );
      case 'network-request-failed':
        return AppText.pick(
          'Интернет байланысы жоқ немесе желілік байланыс қатесі.',
          'Отсутствует интернет-соединение или произошла ошибка сети.',
          en: 'Network connection failed or no internet access.',
          language: lang,
        );
      case 'too-many-requests':
        return AppText.pick(
          'Тым көп сәтсіз әрекеттер жасалды. Кішкене күте тұрыңыз.',
          'Слишком много неудачных попыток. Пожалуйста, подождите немного.',
          en: 'Too many failed login attempts. Please wait a bit.',
          language: lang,
        );
      default:
        if (fallbackMessage != null && (
            fallbackMessage.contains('incorrect') || 
            fallbackMessage.contains('malformed') || 
            fallbackMessage.contains('expired') ||
            fallbackMessage.contains('credential')
        )) {
          return AppText.pick(
            'Енгізілген пошта немесе құпия сөз қате немесе ескірген.',
            'Неверный email или пароль, либо учетные данные устарели.',
            en: 'Incorrect email or password, or credentials have expired.',
            language: lang,
          );
        }
        return fallbackMessage;
    }
  }

  void _submit() {
    setState(() => _localError = null);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();
    final lang = OnboardingProvider.shared.currentLanguage;

    if (email.isEmpty) {
      setState(() {
        _localError = AppText.pick(
          'Электрондық поштаны енгізіңіз.',
          'Введите адрес электронной почты.',
          en: 'Please enter your email.',
          language: lang,
        );
      });
      return;
    }

    // Email basic validation (extremely permissive, allows special symbols like £ if registered in Firebase)
    if (!email.contains('@') || !email.contains('.')) {
      setState(() {
        _localError = AppText.pick(
          'Электрондық пошта пішімі дұрыс емес (мысалы: test@test.kz).',
          'Неверный формат электронной почты (например: test@test.kz).',
          en: 'Invalid email format (e.g. test@test.kz).',
          language: lang,
        );
      });
      return;
    }

    if (password.isEmpty) {
      setState(() {
        _localError = AppText.pick(
          'Құпия сөзді енгізіңіз.',
          'Введите пароль.',
          en: 'Please enter your password.',
          language: lang,
        );
      });
      return;
    }

    if (password.length < 6) {
      setState(() {
        _localError = AppText.pick(
          'Құпия сөз кемінде 6 таңбадан тұруы керек.',
          'Пароль должен состоять минимум из 6 символов.',
          en: 'Password must be at least 6 characters long.',
          language: lang,
        );
      });
      return;
    }

    if (!_isLogin && name.isEmpty) {
      setState(() {
        _localError = AppText.pick(
          'Атыңызды енгізіңіз.',
          'Введите ваше имя.',
          en: 'Please enter your name.',
          language: lang,
        );
      });
      return;
    }

    final auth = context.read<AuthProvider>();
    auth.clearError();

    if (_isLogin) {
      auth.signInWithEmail(email, password);
    } else {
      auth.signUpWithEmail(email, password, name);
    }
  }
}
