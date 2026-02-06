/**
 * @Screen Purpose:
 *   User authentication screen for logging into the application. Handles email/password login,
 *   remembers email if "Remember Me" is checked, and provides navigation to registration,
 *   password recovery, and guest case reporting.
 * 
 * @Called by:
 *   - SplashScreen: When user is not authenticated
 *   - SettingsScreen: After logout
 *   - RegisterScreen: After successful registration
 *   - ForgotPasswordScreen: After password reset
 *   - HomeContentScreen: When authentication fails
 * 
 * @Calls:
 *   - MainScreen: After successful login
 *   - RegisterScreen: When user taps "Sign Up" link
 *   - ForgotPasswordScreen: When user taps "Forgot Password" link
 *   - ReportCaseScreen: When user taps "Report Case without Login" button
 * 
 * @Important Functionalities:
 *   - Email and password validation
 *   - Remember email functionality (SharedPreferences)
 *   - Password visibility toggle
 *   - Language selection (English/Arabic)
 *   - Error handling with translated error messages
 *   - Token storage after successful login
 *   - Guest access to report cases without login
 */
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../utils/error_translator.dart';
import 'main_screen.dart';
import '../main.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'report_case_screen.dart';
import '../config/app_config.dart';

const String _kRememberedEmailKey = 'musaf_login_remembered_email';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  late final FrappeClient _frappeClient;

  bool _rememberMe = false;
  bool _isPasswordVisible = false;
  bool _isSubmitting = false;
  String? _emailError;
  String? _passwordError;
  String? _bannerError;

  @override
  void initState() {
    super.initState();
    _frappeClient = FrappeClient(baseUrl: AppConfig.frappeBaseUrl);
    _loadRememberedEmail();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _frappeClient.dispose();
    super.dispose();
  }

  Future<void> _loadRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final storedEmail = prefs.getString(_kRememberedEmailKey);
    if (!mounted) return;
    if (storedEmail != null && storedEmail.isNotEmpty) {
      // Use SchedulerBinding to avoid closing keyboard during build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _emailController.text = storedEmail;
            _rememberMe = true;
          });
        }
      });
    }
  }

  Future<void> _rememberEmailIfNeeded(String email) async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString(_kRememberedEmailKey, email);
    } else {
      await prefs.remove(_kRememberedEmailKey);
    }
  }

  // التحقق من تنسيق البريد الإلكتروني
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  Future<void> _handleLogin() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final loc = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _emailError = email.isEmpty 
          ? loc.pleaseEnterEmail 
          : (!_isValidEmail(email) ? loc.invalidEmail : null);
      _passwordError = password.isEmpty ? loc.pleaseEnterPassword : null;
      _bannerError = null;
    });

    if (_emailError != null || _passwordError != null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final loginResult = await _frappeClient.login(email: email, password: password);
      final token = loginResult['token'] as String;
      final user = loginResult['user'] as Map<String, dynamic>;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAuthTokenKey, token);
      await prefs.setString(_kUserDataKey, jsonEncode(user));
      await _rememberEmailIfNeeded(email);

      if (!mounted) return;
      setState(() {
        _bannerError = null;
      });

      debugPrint('Login successful - Token: $token, User: $user');

      // Navigate to main screen after successful login
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } on FrappeAuthException catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      final translatedMessage = translateErrorMessage(error.message, loc);
      setState(() {
        _bannerError = translatedMessage;
        if (error.field == FrappeAuthField.email) {
          _emailError = translatedMessage;
        } else if (error.field == FrappeAuthField.password) {
          _passwordError = translatedMessage;
        }
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Login error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.language, color: Color(0xFF5697C1)),
                    onSelected: (String value) async {
                      await changeAppLanguage(Locale(value));
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      const PopupMenuItem<String>(
                        value: 'en',
                        child: Text('English'),
                      ),
                      const PopupMenuItem<String>(
                        value: 'ar',
                        child: Text('العربية'),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 18,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            children: [
                              SizedBox(
                                height: 72,
                                child: Image.asset(
                                  'assets/icon.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                loc.login,
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                                  );
                                },
                                child: RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: Colors.black54,
                                        ),
                                    children: [
                                      TextSpan(text: loc.dontHaveAccount('')),
                                      TextSpan(
                                        text: loc.signUp,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF5697C1),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          if (_bannerError != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              margin: const EdgeInsets.only(bottom: 20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE4E5),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _bannerError!,
                                style: const TextStyle(
                                  color: Color(0xFFB3261E),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          _buildLabel(loc.email),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _emailController,
                            focusNode: _emailFocusNode,
                            hint: loc.pleaseEnterEmail,
                            keyboardType: TextInputType.emailAddress,
                            errorText: _emailError,
                            enabled: !_isSubmitting,
                          ),
                          const SizedBox(height: 20),
                          _buildLabel(loc.password),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _passwordController,
                            focusNode: _passwordFocusNode,
                            hint: loc.pleaseEnterPassword,
                            obscureText: !_isPasswordVisible,
                            errorText: _passwordError,
                            enabled: !_isSubmitting,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                                color: Colors.grey[600],
                              ),
                              onPressed: _isSubmitting
                                  ? null
                                  : () {
                                      setState(() {
                                        _isPasswordVisible = !_isPasswordVisible;
                                      });
                                    },
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                activeColor: const Color(0xFF8EC9E4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                onChanged: _isSubmitting
                                    ? null
                                    : (value) {
                                        setState(() {
                                          _rememberMe = value ?? false;
                                        });
                                      },
                              ),
                              Text(loc.rememberMe),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  foregroundColor: const Color(0xFF5697C1),
                                ),
                                child: Text(loc.forgotPassword),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : () => _handleLogin(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF9FD18C),
                                foregroundColor: Colors.white,
                                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : Text(loc.signIn),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Report Case without login option
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const ReportCaseScreen()),
                              );
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              foregroundColor: const Color(0xFF5697C1),
                            ),
                            child: Text(
                              loc.reportCaseWithoutLogin ?? 'Report Case without Login',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    FocusNode? focusNode,
    required String hint,
    bool obscureText = false,
    TextInputType? keyboardType,
    String? errorText,
    Widget? suffixIcon,
    bool enabled = true,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      obscureText: obscureText,
      enabled: enabled,
      enableInteractiveSelection: true,
      decoration: InputDecoration(
        hintText: hint,
        errorText: errorText,
        filled: true,
        fillColor: const Color(0xFFF5F7FA),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE1E6EC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE1E6EC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF8EC9E4), width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFB3261E), width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFB3261E), width: 1.5),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

