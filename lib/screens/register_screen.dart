/**
 * @Screen Purpose:
 *   User registration screen for creating new accounts. Supports two account types: Paramedic
 *   and Reporter. Validates all input fields including email format, phone number (9 digits),
 *   and password requirements.
 * 
 * @Called by:
 *   - LoginScreen: When user taps "Sign Up" link
 * 
 * @Calls:
 *   - LoginScreen: After successful registration or when user taps "Sign In" link
 * 
 * @Important Functionalities:
 *   - Full name, email, national ID, phone number, and password input
 *   - Account type selection (Paramedic/Reporter)
 *   - Email format validation
 *   - Phone number validation (9 digits, Saudi format with +966 prefix)
 *   - Password visibility toggle
 *   - Password requirements display
 *   - Language selection (English/Arabic)
 *   - Error handling with translated messages
 *   - Form validation before submission
 */
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../main.dart';
import '../utils/error_translator.dart';
import 'login_screen.dart';
import '../config/app_config.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _userNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nationalIdController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _phoneFocusNode = FocusNode();

  late final FrappeClient _frappeClient;

  bool _isPasswordVisible = false;
  bool _isSubmitting = false;
  String? _membershipType; // 'paramedic' or 'reporter'
  String? _userNameError;
  String? _emailError;
  String? _nationalIdError;
  String? _phoneError;
  String? _passwordError;
  String? _membershipError;
  String? _bannerError;

  @override
  void initState() {
    super.initState();
    _frappeClient = FrappeClient(baseUrl: AppConfig.frappeBaseUrl);
  }


  @override
  void dispose() {
    _userNameController.dispose();
    _emailController.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _phoneFocusNode.dispose();
    _frappeClient.dispose();
    super.dispose();
  }

  // التحقق من تنسيق البريد الإلكتروني
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  // التحقق من رقم الجوال (9 أرقام بالضبط)
  bool _isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^\d{9}$');
    return phoneRegex.hasMatch(phone);
  }

  Future<void> _handleRegister() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final loc = AppLocalizations.of(context)!;
    final userName = _userNameController.text.trim();
    final email = _emailController.text.trim();
    final nationalId = _nationalIdController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _userNameError = userName.isEmpty ? loc.pleaseEnterFullName : null;
      _emailError = email.isEmpty 
          ? loc.pleaseEnterEmail 
          : (!_isValidEmail(email) ? loc.invalidEmail : null);
      _nationalIdError = nationalId.isEmpty ? loc.pleaseEnterId : null;
      _phoneError = phone.isEmpty 
          ? loc.pleaseEnterPhoneNumber 
          : (!_isValidPhone(phone) ? loc.invalidPhoneNumber : null);
      _passwordError = password.isEmpty ? loc.pleaseEnterPassword : null;
      _membershipError = _membershipType == null ? loc.pleaseSelectAccountType : null;
      _bannerError = null;
    });

    if (_userNameError != null || _emailError != null || _nationalIdError != null || _phoneError != null || _passwordError != null || _membershipError != null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _frappeClient.register(
        fullName: userName,
        email: email,
        nationalId: nationalId,
        phone: phone,
        password: password,
        membership: _membershipType!,
      );
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.accountCreatedSuccessfully),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF8EC9E4),
        ),
      );
      
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } on FrappeAuthException catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = translateErrorMessage(error.message, loc);
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Register error: $error');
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
                                loc.createAccount,
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                              );
                            },
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Colors.black54,
                                    ),
                                children: [
                                  TextSpan(text: loc.alreadyHaveAccount('')),
                                  TextSpan(
                                    text: loc.signIn,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF5697C1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
                          _buildLabel(loc.fullName),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _userNameController,
                            hint: loc.pleaseEnterFullName,
                            errorText: _userNameError,
                            enabled: !_isSubmitting,
                          ),
                          const SizedBox(height: 20),
                          _buildLabel(loc.email),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _emailController,
                            hint: loc.pleaseEnterEmail,
                            keyboardType: TextInputType.emailAddress,
                            errorText: _emailError,
                            enabled: !_isSubmitting,
                          ),
                          const SizedBox(height: 20),
                          _buildLabel(loc.nationalId),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _nationalIdController,
                            hint: loc.pleaseEnterId,
                            keyboardType: TextInputType.number,
                            maxLength: 10,
                            errorText: _nationalIdError,
                            enabled: !_isSubmitting,
                          ),
                          const SizedBox(height: 20),
                          _buildLabel(loc.phoneNumber),
                          const SizedBox(height: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildPhoneField(
                                controller: _phoneController,
                                focusNode: _phoneFocusNode,
                                enabled: !_isSubmitting,
                              ),
                              if (_phoneError != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8, left: 12),
                                  child: Text(
                                    _phoneError!,
                                    style: const TextStyle(
                                      color: Color(0xFFB3261E),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _buildLabel(loc.password),
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _passwordController,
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
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(
                              loc.passwordRequirements,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildLabel(loc.accountType),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: _isSubmitting
                                      ? null
                                      : () {
                                          setState(() {
                                            _membershipType = 'paramedic';
                                            _membershipError = null;
                                          });
                                        },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    decoration: BoxDecoration(
                                      color: _membershipType == 'paramedic'
                                          ? const Color(0xFF8EC9E4).withValues(alpha: 0.2)
                                          : const Color(0xFFF5F7FA),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: _membershipType == 'paramedic'
                                            ? const Color(0xFF8EC9E4)
                                            : const Color(0xFFE1E6EC),
                                        width: _membershipType == 'paramedic' ? 2 : 1,
                                      ),
                                    ),
                                    child: Text(
                                      'Paramedic / مسعف',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: _membershipType == 'paramedic'
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        color: _membershipType == 'paramedic'
                                            ? const Color(0xFF8EC9E4)
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: _isSubmitting
                                      ? null
                                      : () {
                                          setState(() {
                                            _membershipType = 'reporter';
                                            _membershipError = null;
                                          });
                                        },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    decoration: BoxDecoration(
                                      color: _membershipType == 'reporter'
                                          ? const Color(0xFF8EC9E4).withValues(alpha: 0.2)
                                          : const Color(0xFFF5F7FA),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: _membershipType == 'reporter'
                                            ? const Color(0xFF8EC9E4)
                                            : const Color(0xFFE1E6EC),
                                        width: _membershipType == 'reporter' ? 2 : 1,
                                      ),
                                    ),
                                    child: Text(
                                      'Reporter / مبلغ',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: _membershipType == 'reporter'
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        color: _membershipType == 'reporter'
                                            ? const Color(0xFF8EC9E4)
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_membershipError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _membershipError!,
                                style: const TextStyle(
                                  color: Color(0xFFB3261E),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : () => _handleRegister(),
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
                                  : Text(loc.createAccount),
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
    required String hint,
    bool obscureText = false,
    TextInputType? keyboardType,
    String? errorText,
    Widget? suffixIcon,
    bool enabled = true,
    int? maxLength,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      enabled: enabled,
      maxLength: maxLength,
      buildCounter: maxLength != null 
          ? (context, {required currentLength, required isFocused, maxLength}) => null 
          : null, // Hide counter when maxLength is set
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

  Widget _buildPhoneField({
    required TextEditingController controller,
    FocusNode? focusNode,
    bool enabled = true,
  }) {
    final loc = AppLocalizations.of(context);
    
    return RepaintBoundary(
      child: Directionality(
        textDirection: TextDirection.ltr, // Force LTR for phone field
        child: TextField(
          key: const ValueKey('phone_field'),
          controller: controller,
          focusNode: focusNode,
          keyboardType: TextInputType.phone,
          enabled: enabled,
          textDirection: TextDirection.ltr, // Always LTR for phone numbers
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
          ],
          enableInteractiveSelection: true,
          decoration: InputDecoration(
            hintText: loc?.pleaseEnterPhoneNumber ?? 'Please enter your phone number',
          filled: true,
          fillColor: const Color(0xFFF5F7FA),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          prefixIcon: Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: Colors.grey[300]!, width: 1),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/sa-round-250.png',
                  width: 24,
                  height: 24,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox(width: 24, height: 24);
                  },
                ),
                const SizedBox(width: 8),
                const Text(
                  '+966',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  textDirection: TextDirection.ltr,
                ),
              ],
            ),
          ),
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
      ),
        ),
      ),
    );
  }
}

