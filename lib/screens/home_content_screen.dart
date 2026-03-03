/**
 * @Screen Purpose:
 *   Home screen content displayed in the main screen's home tab. Shows welcome message and action
 *   cards for "Report Case" and "Register Case" based on user role. Handles role-based UI visibility.
 * 
 * @Called by:
 *   - MainScreen: As the default home tab content (index 0)
 * 
 * @Calls:
 *   - ReportCaseScreen: When user taps "Report Case" card
 *   - RegisterCaseListScreen: When user taps "Register Case" card (if user has Register Case role)
 *   - LoginScreen: When authentication fails or token is invalid
 * 
 * @Important Functionalities:
 *   - Role-based UI rendering (Report Case vs Register Case roles)
 *   - User profile fetching and role extraction
 *   - Conditional display of Register Case card based on permissions
 *   - Authentication token validation
 *   - Loading states during profile fetch
 *   - Error handling for authentication failures
 */
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../config/app_config.dart';
import 'login_screen.dart';
import 'register_case_list_screen.dart';
import 'report_case_screen.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class HomeContentScreen extends StatefulWidget {
  const HomeContentScreen({super.key});

  @override
  State<HomeContentScreen> createState() => _HomeContentScreenState();
}

class _HomeContentScreenState extends State<HomeContentScreen> {
  FrappeClient? _client;
  String? _roleProfile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initClient();
  }

  Future<void> _initClient() async {
    final token = GetStorage().read<String>(_kAuthTokenKey);
    final userJson = GetStorage().read<String>(_kUserDataKey);
    
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
      return;
    }
    
    final client = FrappeClient(baseUrl: AppConfig.frappeBaseUrl)..setAuthToken(token);
    if (userJson != null && userJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(userJson);
        if (decoded is Map<String, dynamic>) {
          client.setCurrentUser(decoded);
          final roleProfile = decoded['role_profile'] as String?;
          if (roleProfile != null && roleProfile.isNotEmpty) {
            setState(() {
              _roleProfile = roleProfile;
              _client = client;
              _loading = false;
            });
            return;
          }
        }
      } catch (_) {
        // ignore JSON errors
      }
    }
    
    try {
      final profile = await client.fetchProfile();
      if (mounted) {
        final roleProfile = profile['role_profile'] as String?;
        setState(() {
          _roleProfile = roleProfile;
          _client = client;
          _loading = false;
        });
      }
    } on FrappeAuthException catch (e) {
      // Token is invalid, clear it and redirect to login
      GetStorage().remove(_kAuthTokenKey);
      GetStorage().remove(_kUserDataKey);
      
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _client = client;
          _loading = false;
        });
      }
    }
  }

  bool get _hasReportCaseRole => _roleProfile == 'Report Case';
  bool get _hasRegisterCaseRole => _roleProfile == 'Register Case';
  bool get _shouldHideRegisterCase => _hasReportCaseRole && !_hasRegisterCaseRole;
  bool get _shouldDisableRegisterCase => !_hasRegisterCaseRole;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(
              loc?.rapidCare ?? 'RapidCare',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              loc?.paramedic ?? 'Paramedic',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ReportCaseScreen()),
                      );
                    },
                    child: _buildActionCard(
                      context,
                      title: loc?.reportCase ?? 'Report Case',
                      subtitle: loc?.rapidAlertsForTeamResponse ?? 'Rapid alerts for team response',
                      icon: Icons.playlist_add,
                    ),
                  ),
                ),
                if (!_loading && !_shouldHideRegisterCase) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: GestureDetector(
                      onTap: _shouldDisableRegisterCase
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const RegisterCaseListScreen()),
                              );
                            },
                      child: Opacity(
                        opacity: _shouldDisableRegisterCase ? 0.5 : 1.0,
                        child: _buildActionCard(
                          context,
                          title: loc?.registerCase ?? 'Register Case',
                          subtitle: loc?.recordAndTrackCase ?? 'Record and track a case',
                          icon: Icons.description_outlined,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(BuildContext context,
      {required String title,
      required String subtitle,
      required IconData icon,
      bool disabled = false}) {
    return ConstrainedBox(
      // Ensures both action cards have consistent height even if one subtitle wraps.
      constraints: const BoxConstraints(minHeight: 140),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: disabled ? 0.5 : 0.85),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: disabled ? 0.02 : 0.05),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFF8EC9E4).withValues(alpha: disabled ? 0.08 : 0.15),
              ),
              child: Icon(icon, size: 18, color: disabled ? Colors.grey : Colors.black87),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: disabled ? Colors.grey : Colors.black87,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: disabled ? Colors.grey : Colors.black54,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

