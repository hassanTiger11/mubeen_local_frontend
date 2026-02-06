/**
 * @Screen Purpose:
 *   Password recovery screen with multi-step process: email entry, OTP verification, and new
 *   password setup. Guides users through resetting their forgotten password.
 * 
 * @Called by:
 *   - LoginScreen: When user taps "Forgot Password" link
 * 
 * @Calls:
 *   - LoginScreen: After successful password reset, when going back, or canceling
 * 
 * @Important Functionalities:
 *   - Three-step process: Email → OTP → New Password
 *   - Email validation
 *   - OTP sending and verification (6-digit code)
 *   - New password and confirm password matching
 *   - Password visibility toggles
 *   - Step navigation (back button between steps)
 *   - Error handling with translated messages
 *   - Language selection (English/Arabic)
 *   - Success message after password reset
 */
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../utils/error_translator.dart';
import '../config/app_config.dart';
import '../main.dart';
import 'login_screen.dart';

enum ResetPasswordStep { email, otp, newPassword }

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _otpFocusNode = FocusNode();
  final FocusNode _newPasswordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  late final FrappeClient _frappeClient;

  ResetPasswordStep _currentStep = ResetPasswordStep.email;
  bool _isSubmitting = false;
  String? _emailError;
  String? _otpError;
  String? _newPasswordError;
  String? _confirmPasswordError;
  String? _bannerError;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  String? _userEmail;
  String? _verifiedOtp;

  @override
  void initState() {
    super.initState();
    _frappeClient = FrappeClient(baseUrl: AppConfig.frappeBaseUrl);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _emailFocusNode.dispose();
    _otpFocusNode.dispose();
    _newPasswordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    _frappeClient.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final loc = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();

    setState(() {
      _emailError = email.isEmpty ? loc.pleaseEnterEmail : null;
      _bannerError = null;
    });

    if (_emailError != null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _frappeClient.forgotPassword(email: email);

      if (!mounted) return;
      setState(() {
        _userEmail = email;
        _currentStep = ResetPasswordStep.otp;
        _bannerError = null;
      });
    } on FrappeAuthException catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      final translatedMessage = translateErrorMessage(error.message, loc);
      setState(() {
        _bannerError = translatedMessage;
        if (error.field == FrappeAuthField.email) {
          _emailError = translatedMessage;
        }
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Send OTP error: $error');
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.unableToSendPasswordReset ?? 'Unable to send password reset code. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _handleVerifyOtp() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final loc = AppLocalizations.of(context)!;
    final otp = _otpController.text.trim();

    setState(() {
      _otpError = otp.isEmpty ? (loc.pleaseEnterOtp ?? 'Please enter the verification code') : null;
      if (otp.length != 6) {
        _otpError = loc.invalidOtp ?? 'Please enter a valid 6-digit code';
      }
      _bannerError = null;
    });

    if (_otpError != null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _frappeClient.verifyPasswordResetOtp(
        email: _userEmail!,
        otp: otp,
      );

      if (!mounted) return;
      setState(() {
        _verifiedOtp = otp;
        _currentStep = ResetPasswordStep.newPassword;
        _bannerError = null;
      });
    } on FrappeAuthException catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      final translatedMessage = translateErrorMessage(error.message, loc);
      setState(() {
        _bannerError = translatedMessage;
        if (error.field == FrappeAuthField.otp) {
          _otpError = translatedMessage;
        }
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Verify OTP error: $error');
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.invalidOtp ?? 'Invalid verification code. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _handleResetPassword() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final loc = AppLocalizations.of(context)!;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    setState(() {
      _newPasswordError = newPassword.isEmpty ? loc.pleaseEnterPassword : null;
      _confirmPasswordError = confirmPassword.isEmpty ? loc.pleaseEnterPassword : null;
      _bannerError = null;
    });

    if (newPassword.isEmpty || confirmPassword.isEmpty) {
      return;
    }

    if (newPassword != confirmPassword) {
      setState(() {
        _confirmPasswordError = loc.passwordsDoNotMatch ?? 'Passwords do not match';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _frappeClient.resetPassword(
        email: _userEmail!,
        otp: _verifiedOtp!,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );

      if (!mounted) return;
      
      // Show success message and navigate to login
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.passwordResetSuccessfully ?? 'Password reset successfully. Please login with your new password.'),
          backgroundColor: const Color(0xFF2E7D32),
          duration: const Duration(seconds: 3),
        ),
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } on FrappeAuthException catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      final translatedMessage = translateErrorMessage(error.message, loc);
      setState(() {
        _bannerError = translatedMessage;
        if (error.field == FrappeAuthField.password) {
          _newPasswordError = translatedMessage;
        }
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Reset password error: $error');
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.unableToResetPassword ?? 'Unable to reset password. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _goBack() {
    if (_currentStep == ResetPasswordStep.email) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else if (_currentStep == ResetPasswordStep.otp) {
      setState(() {
        _currentStep = ResetPasswordStep.email;
        _otpController.clear();
        _otpError = null;
        _bannerError = null;
      });
    } else if (_currentStep == ResetPasswordStep.newPassword) {
      setState(() {
        _currentStep = ResetPasswordStep.otp;
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        _newPasswordError = null;
        _confirmPasswordError = null;
        _bannerError = null;
      });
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
                                      loc.forgotPasswordTitle ?? loc.forgotPassword,
                                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: Colors.black87,
                                          ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _getStepInstructions(loc),
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Colors.black54,
                                          ),
                                      textAlign: TextAlign.center,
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
                                _buildStepContent(loc),
                                const SizedBox(height: 16),
                                TextButton(
                                  onPressed: _isSubmitting ? null : _goBack,
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF5697C1),
                                  ),
                                  child: Text(_currentStep == ResetPasswordStep.email 
                                      ? (loc.backToLogin ?? 'Back to Login')
                                      : (loc.back ?? 'Back')),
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

  String _getStepInstructions(AppLocalizations loc) {
    switch (_currentStep) {
      case ResetPasswordStep.email:
        return loc.forgotPasswordInstructions ?? 'Enter your email address and we will send you a verification code.';
      case ResetPasswordStep.otp:
        return loc.enterOtpInstructions ?? 'Enter the 6-digit code sent to your email.';
      case ResetPasswordStep.newPassword:
        return loc.enterNewPasswordInstructions ?? 'Enter your new password.';
    }
  }

  Widget _buildStepContent(AppLocalizations loc) {
    switch (_currentStep) {
      case ResetPasswordStep.email:
        return _buildEmailStep(loc);
      case ResetPasswordStep.otp:
        return _buildOtpStep(loc);
      case ResetPasswordStep.newPassword:
        return _buildNewPasswordStep(loc);
    }
  }

  Widget _buildEmailStep(AppLocalizations loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : () => _handleSendOtp(),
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
                : Text(loc.sendCode ?? 'Send Code'),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep(AppLocalizations loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLabel(loc.verificationCode ?? 'Verification Code'),
        const SizedBox(height: 8),
        _buildTextField(
          controller: _otpController,
          focusNode: _otpFocusNode,
          hint: loc.enterOtp ?? 'Enter 6-digit code',
          keyboardType: TextInputType.number,
          errorText: _otpError,
          enabled: !_isSubmitting,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : () => _handleVerifyOtp(),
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
                : Text(loc.verify ?? 'Verify'),
          ),
        ),
      ],
    );
  }

  Widget _buildNewPasswordStep(AppLocalizations loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLabel(loc.newPassword),
        const SizedBox(height: 8),
        _buildTextField(
          controller: _newPasswordController,
          focusNode: _newPasswordFocusNode,
          hint: loc.pleaseEnterPassword,
          obscureText: !_isPasswordVisible,
          errorText: _newPasswordError,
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
        const SizedBox(height: 20),
        _buildLabel(loc.confirmNewPassword),
        const SizedBox(height: 8),
        _buildTextField(
          controller: _confirmPasswordController,
          focusNode: _confirmPasswordFocusNode,
          hint: loc.pleaseEnterPassword,
          obscureText: !_isConfirmPasswordVisible,
          errorText: _confirmPasswordError,
          enabled: !_isSubmitting,
          suffixIcon: IconButton(
            icon: Icon(
              _isConfirmPasswordVisible ? Icons.visibility_off : Icons.visibility,
              color: Colors.grey[600],
            ),
            onPressed: _isSubmitting
                ? null
                : () {
                    setState(() {
                      _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                    });
                  },
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : () => _handleResetPassword(),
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
                : Text(loc.resetPassword ?? 'Reset Password'),
          ),
        ),
      ],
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
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      obscureText: obscureText,
      enabled: enabled,
      enableInteractiveSelection: true,
      inputFormatters: inputFormatters,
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
