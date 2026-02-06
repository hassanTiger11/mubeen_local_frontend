/**
 * @Screen Purpose:
 *   User settings and profile management screen. Allows users to view and edit personal information,
 *   change password, update avatar, change language, logout, and delete account.
 * 
 * @Called by:
 *   - MainScreen: As the settings tab content (index 2)
 * 
 * @Calls:
 *   - LoginScreen: After logout or account deletion
 * 
 * @Important Functionalities:
 *   - Personal information editing (full name, email, age, medical ID, national ID)
 *   - Avatar upload from gallery or camera
 *   - Password change (old password, new password, confirm password)
 *   - Language selection (English/Arabic) with app-wide language change
 *   - Expandable sections for Personal Information and Security Preferences
 *   - Edit mode toggle for profile fields
 *   - Account deletion with confirmation dialog
 *   - Logout functionality
 *   - Profile data loading and saving
 *   - Error handling and validation
 */
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/frappe_client.dart';
import '../l10n/app_localizations.dart';
import '../utils/error_translator.dart';
import '../main.dart';
import 'login_screen.dart';
import '../config/app_config.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _medicalIdController = TextEditingController();
  final TextEditingController _nationalIdController = TextEditingController();

  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  late FrappeClient _client;

  bool _personalExpanded = false;
  bool _securityExpanded = false;
  bool _loading = true;
  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _isEditable = false;
  bool _uploadingAvatar = false;
  bool _deletingAccount = false;

  String? _avatarUrl;

  String? _bannerError;
  String _language = 'en';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);
    
    // Load saved language preference
    final savedLanguage = prefs.getString('app_language') ?? 'en';
    if (mounted) {
      setState(() {
        _language = savedLanguage;
      });
    }
    
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _loading = false;
        _bannerError = loc?.youAreNotLoggedIn ?? 'You are not logged in.';
      });
      return;
    }

    final client = FrappeClient(baseUrl: AppConfig.frappeBaseUrl)..setAuthToken(token);
    if (userJson != null && userJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(userJson);
        if (decoded is Map<String, dynamic>) {
          client.setCurrentUser(decoded);
        }
      } catch (_) {
        // ignore JSON errors, profile call will refresh user info
      }
    }

    _client = client;

    await _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _bannerError = null;
    });
    try {
      final profile = await _client.fetchProfile();
      if (!mounted) return;
      setState(() {
        _fullNameController.text = (profile['full_name'] as String?) ?? '';
        _emailController.text = (profile['email'] as String?) ?? '';
        _ageController.text = (profile['age'] as String?) ?? '';
        _medicalIdController.text = (profile['medical_id'] as String?) ?? '';
        _nationalIdController.text = (profile['national_id'] as String?) ?? '';
        // لا نغيّر قيمة _language هنا حتى تبقى متوافقة مع لغة التطبيق الفعلية
        final rawAvatar = (profile['user_image'] as String?) ??
            (profile['image'] as String?) ??
            (profile['avatar'] as String?);
        _avatarUrl = _resolveAvatarUrl(rawAvatar);
        _loading = false;
      });
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = translateErrorMessage(e.message, loc);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.failedToLoadProfile ?? 'Failed to load profile.';
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAuthTokenKey);
    await prefs.remove(_kUserDataKey);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final loc = AppLocalizations.of(context);
    
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc?.deleteAccount ?? 'Delete Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(loc?.deleteAccountConfirmation ?? 'Are you sure you want to delete your account? This action cannot be undone.'),
            const SizedBox(height: 12),
            Text(
              loc?.deleteAccountWarning ?? 'All your data will be permanently deleted.',
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(loc?.confirmDelete ?? 'Confirm Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _deletingAccount = true;
      _bannerError = null;
    });

    try {
      await _client.deleteAccount();
      
      // Clear local data
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kAuthTokenKey);
      await prefs.remove(_kUserDataKey);
      
      if (!mounted) return;
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc?.accountDeletedSuccessfully ?? 'Your account has been deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      
      // Navigate to login screen
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = translateErrorMessage(e.message, loc);
      });
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.failedToDeleteAccount ?? 'Failed to delete account. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _deletingAccount = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_savingProfile) return;
    setState(() {
      _savingProfile = true;
      _bannerError = null;
    });
    try {
      await _client.updateUserProfile(
        fullName: _fullNameController.text.trim(),
        email: _emailController.text.trim(),
        nationalId: _nationalIdController.text.trim(),
        age: _ageController.text.trim().isEmpty ? null : _ageController.text.trim(),
        medicalId: _medicalIdController.text.trim().isEmpty ? null : _medicalIdController.text.trim(),
      );
      await _loadProfile();
      setState(() {
        _isEditable = false;
      });
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = translateErrorMessage(e.message, loc);
      });
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.failedToSaveChanges ?? 'Failed to save changes.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _savingProfile = false;
        });
      }
    }
  }

  Future<void> _savePassword() async {
    if (_savingPassword) return;
    setState(() {
      _savingPassword = true;
      _bannerError = null;
    });
    try {
      await _client.updatePassword(
        oldPassword: _oldPasswordController.text,
        newPassword: _newPasswordController.text,
        confirmPassword: _confirmPasswordController.text,
      );
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc?.passwordUpdatedSuccessfully ?? 'Password updated successfully.'),backgroundColor: Colors.green),
      );
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      // Reset form to read-only mode after successful password update
      setState(() {
        _isEditable = false;
      });
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = translateErrorMessage(e.message, loc);
      });
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.failedToUpdatePassword ?? 'Failed to update password.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _savingPassword = false;
        });
      }
    }
  }

  Future<void> _pickAvatar(ImageSource source) async {
    if (_uploadingAvatar) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() {
        _uploadingAvatar = true;
        _bannerError = null;
      });

      final bytes = await File(picked.path).readAsBytes();
      final base64Data = base64Encode(bytes);

      final url = await _client.updateUserAvatar(
        filename: picked.name,
        base64Data: base64Data,
      );

      if (!mounted) return;
      setState(() {
        _avatarUrl = _resolveAvatarUrl(url);
        _uploadingAvatar = false;
      });
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = translateErrorMessage(e.message, loc);
        _uploadingAvatar = false;
      });
    } catch (_) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.failedToUpdateAvatar ?? 'Failed to update avatar.';
        _uploadingAvatar = false;
      });
    }
  }

  String? _resolveAvatarUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    return '${AppConfig.frappeBaseUrl}$url';
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    _medicalIdController.dispose();
    _nationalIdController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewInsets.bottom,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight),
                        child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          Text(
                            loc?.settings ?? 'Settings',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: Icon(
                              _isEditable ? Icons.check_circle_outline : Icons.edit_outlined,
                              color: Colors.black54,
                            ),
                            onPressed: () {
                              setState(() {
                                _personalExpanded = true;
                                _isEditable = !_isEditable;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              showModalBottomSheet(
                                context: context,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                ),
                                builder: (context) => SafeArea(
                                  child: Wrap(
                                    children: [
                                      ListTile(
                                        leading: const Icon(Icons.photo_library_outlined),
                                        title: Text(loc?.chooseFromGallery ?? 'Choose from Gallery'),
                                        onTap: () {
                                          Navigator.of(context).pop();
                                          _pickAvatar(ImageSource.gallery);
                                        },
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.photo_camera_outlined),
                                        title: Text(loc?.takeAPhoto ?? 'Take a Photo'),
                                        onTap: () {
                                          Navigator.of(context).pop();
                                          _pickAvatar(ImageSource.camera);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                CircleAvatar(
                            radius: 40,
                                  backgroundColor: Colors.grey[200],
                                  backgroundImage: _avatarUrl != null && _avatarUrl!.isNotEmpty
                                      ? NetworkImage(_avatarUrl!)
                                      : null,
                                  child: (_avatarUrl == null || _avatarUrl!.isEmpty)
                                      ? const Icon(Icons.person_outline, size: 56, color: Colors.black87)
                                      : null,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF8EC9E4),
                                      shape: BoxShape.circle,
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    child: _uploadingAvatar
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 1.8,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(Colors.white),
                                            ),
                                          )
                                        : const Icon(
                                            Icons.camera_alt_outlined,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                                    _fullNameController.text.isEmpty
                                        ? (loc?.userName ?? 'User Name')
                                        : _fullNameController.text,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 48),
                      child: Column(
                        children: [
                          SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton(
                          onPressed: _logout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[600],
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                              child: Text(loc?.logout ?? 'Logout'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: ElevatedButton(
                              onPressed: _deletingAccount ? null : _deleteAccount,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red[600],
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                disabledBackgroundColor: Colors.grey[400],
                              ),
                              child: _deletingAccount
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : Text(loc?.deleteAccount ?? 'Delete Account'),
                        ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_bannerError != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _bannerError!,
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                              ),
                            const SizedBox(height: 12),
                            Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: Column(
                          children: [
                            _buildExpandableCard(
                              title: loc?.personalInformation ?? 'Personal Information',
                              expanded: _personalExpanded,
                              onChanged: (value) {
                                setState(() {
                                  _personalExpanded = value;
                                });
                              },
                              child: _buildPersonalForm(),
                            ),
                            const SizedBox(height: 16),
                            _buildExpandableCard(
                              title: loc?.securityPreferences ?? 'Security Preferences',
                              expanded: _securityExpanded,
                              onChanged: (value) {
                                setState(() {
                                  _securityExpanded = value;
                                });
                              },
                              child: _buildSecurityForm(),
                            ),
                          ],
                      ),
                    ),
                  ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildExpandableCard({
    required String title,
    required bool expanded,
    required ValueChanged<bool> onChanged,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            ListTile(
              title: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              trailing: Icon(
                expanded ? Icons.expand_less : Icons.expand_more,
                color: Colors.black45,
              ),
              onTap: () => onChanged(!expanded),
            ),
            if (expanded)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                color: Colors.grey[50],
                child: child,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    bool obscureText = false,
    String? Function(BuildContext)? getLabel,
    String? hintText,
    bool alwaysEditable = false,
  }) {
    final displayLabel = getLabel != null ? getLabel(context) : label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          displayLabel ?? label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          readOnly: !_isEditable && !alwaysEditable,
          decoration: InputDecoration(
            filled: true,
            fillColor: (_isEditable || alwaysEditable) ? Colors.white : Colors.grey[200],
            hintText: hintText,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE1E4E8)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE1E4E8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF8EC9E4), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormButtons(VoidCallback onSave) {
    if (!_isEditable) {
      return const SizedBox.shrink();
    }
    final loc = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () {
              setState(() {
                _isEditable = false;
              });
              _loadProfile();
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFE1E4E8)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(loc?.cancel ?? 'Cancel'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: onSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[700],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(loc?.saveChanges ?? 'Save Changes'),
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageSelector() {
    final loc = AppLocalizations.of(context);
    return Row(
      children: [
        Text(
          loc?.language ?? 'Language',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.black87),
        ),
        const SizedBox(width: 12),
        ChoiceChip(
          label: Text(loc?.english ?? 'English'),
          selected: _language == 'en',
          onSelected: (selected) async {
            if (selected) {
              setState(() {
                _language = 'en';
              });
              await changeAppLanguage(const Locale('en'));
            }
          },
        ),
        const SizedBox(width: 8),
        ChoiceChip(
          label: Text(loc?.arabic ?? 'العربية'),
          selected: _language == 'ar',
          onSelected: (selected) async {
            if (selected) {
              setState(() {
                _language = 'ar';
              });
              await changeAppLanguage(const Locale('ar'));
            }
          },
        ),
      ],
    );
  }

  Widget _buildPersonalForm() {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTextField(label: loc?.fullName ?? 'Full Name', controller: _fullNameController),
        const SizedBox(height: 12),
        _buildTextField(label: loc?.email ?? 'Email', controller: _emailController),
        const SizedBox(height: 12),
        _buildTextField(label: loc?.age ?? 'Age', controller: _ageController),
        const SizedBox(height: 12),
        _buildTextField(label: loc?.medicalId ?? 'Medical ID', controller: _medicalIdController),
        const SizedBox(height: 12),
        _buildTextField(label: loc?.nationalId ?? 'National ID', controller: _nationalIdController),
        const SizedBox(height: 16),
        _buildLanguageSelector(),
        const SizedBox(height: 16),
        _buildFormButtons(_savingProfile ? () {} : _saveProfile),
      ],
    );
  }

  Widget _buildSecurityForm() {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTextField(label: loc?.oldPassword ?? 'Old Password', controller: _oldPasswordController, obscureText: true),
        const SizedBox(height: 12),
        _buildTextField(label: loc?.newPassword ?? 'New Password', controller: _newPasswordController, obscureText: true),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Text(
            loc?.passwordRequirements ?? 'Password must be at least 6 characters and contain A-Z, a-z, 0-9 and symbols',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildTextField(label: loc?.confirmNewPassword ?? 'Confirm New Password', controller: _confirmPasswordController, obscureText: true),
        const SizedBox(height: 16),
        _buildFormButtons(_savingPassword ? () {} : _savePassword),
      ],
    );
  }
}

// Content widget for MainScreen - just an alias
class SettingsScreenContent extends SettingsScreen {
  const SettingsScreenContent({super.key});
}

