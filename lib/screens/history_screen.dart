/**
 * @Screen Purpose:
 *   Case history screen displaying lists of both reported cases and registered cases. Allows
 *   users to view their case history, search cases, filter by type, and navigate to case details.
 *   Supports role-based filtering (Report Case vs Register Case roles).
 * 
 * @Called by:
 *   - MainScreen: As the cases tab content (index 1)
 * 
 * @Calls:
 *   - ViewCaseDetailsScreen: When user taps on a registered case (Main Chat case)
 *   - ViewReportedCaseScreen: When user taps on a reported case
 *   - RegisterCaseFieldsScreen: When editing an existing case
 *   - RegisterCaseStartScreen: When continuing registration of an accepted case
 * 
 * @Important Functionalities:
 *   - Dual list display: Reported Cases and Registered Cases
 *   - Tab switching between case types
 *   - Search functionality across cases
 *   - Case filtering and sorting
 *   - Role-based UI (hides registered cases tab for Report Case only users)
 *   - Case status display
 *   - Date/time formatting
 *   - Pull-to-refresh
 *   - Loading states and error handling
 *   - Authentication validation
 *   - Case detail navigation
 *   - Case editing and continuation
 */
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../utils/error_translator.dart';
import 'view_case_details_screen.dart';
import 'view_report_case_screen.dart';
import 'register_case_fields_screen.dart';
import 'register_case_start_screen.dart';
import '../models/main_chat_payload.dart';
import '../config/app_config.dart';
// No longer need to import home_screen
// Removed unused import
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late FrappeClient _client;
  bool _loading = true;
  String? _bannerError;
  List<Map<String, dynamic>> _reportCases = [];
  List<Map<String, dynamic>> _mainChatCases = [];
  String _searchQuery = '';
  String _selectedType = 'reported'; // 'registered' or 'reported'
  String? _roleProfile;

  @override
  void initState() {
    super.initState();
    _initClient();
  }

  Future<void> _initClient() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);
    
    if (token == null || token.isEmpty) {
      if (mounted) {
        final loc = AppLocalizations.of(context);
        setState(() {
          _loading = false;
          _bannerError = loc?.youAreNotLoggedIn ?? 'You are not logged in.';
        });
      }
      return;
    }
    
    final client = FrappeClient(baseUrl: AppConfig.frappeBaseUrl)..setAuthToken(token);
    String? roleProfile;
    if (userJson != null && userJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(userJson);
        if (decoded is Map<String, dynamic>) {
          client.setCurrentUser(decoded);
          // Extract role_profile from user data
          roleProfile = decoded['role_profile'] as String?;
        }
      } catch (_) {
        // ignore JSON errors
      }
    }
    
    setState(() {
      _client = client;
      _roleProfile = roleProfile;
      // If user has Report Case role, ensure selected type is 'reported'
      if (roleProfile == 'Report Case') {
        _selectedType = 'reported';
      }
    });
    
    await _loadCases();
  }

  Future<void> _loadCases() async {
    if (_selectedType == 'reported') {
      await _loadReportCases();
    } else {
      await _loadMainChatCases();
    }
  }

  Future<void> _loadReportCases() async {
    setState(() {
      _loading = true;
      _bannerError = null;
    });
    
    try {
      final cases = await _client.getReportCases();
      if (!mounted) return;
      setState(() {
        _reportCases = cases;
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
        _bannerError = loc?.failedToLoadCases ?? 'Failed to load cases.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMainChatCases() async {
    setState(() {
      _loading = true;
      _bannerError = null;
    });
    
    try {
      final cases = await _client.getMainChatCases();
      if (!mounted) return;
      setState(() {
        _mainChatCases = cases;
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
        _bannerError = loc?.failedToLoadCases ?? 'Failed to load cases.';
        _loading = false;
      });
    }
  }

  String _formatTimeAgo(String? dateString, AppLocalizations? loc, BuildContext context) {
    if (dateString == null || dateString.isEmpty) {
      return loc?.justNow ?? 'Just now';
    }
    
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      
      if (difference.inMinutes < 1) {
        return loc?.justNow ?? 'Just now';
      } else if (difference.inMinutes < 60) {
        final minutes = difference.inMinutes;
        final minuteText = minutes == 1 
            ? (loc?.minute ?? 'minute')
            : (loc?.minutes ?? 'minutes');
        final agoText = loc?.ago ?? 'ago';
        // In Arabic, "منذ" comes before the number
        return isRtl ? '$agoText $minutes $minuteText' : '$minutes $minuteText $agoText';
      } else if (difference.inHours < 24) {
        final hours = difference.inHours;
        final hourText = hours == 1 
            ? (loc?.hour ?? 'hour')
            : (loc?.hours ?? 'hours');
        final agoText = loc?.ago ?? 'ago';
        return isRtl ? '$agoText $hours $hourText' : '$hours $hourText $agoText';
      } else {
        final days = difference.inDays;
        final dayText = days == 1 
            ? (loc?.day ?? 'day')
            : (loc?.days ?? 'days');
        final agoText = loc?.ago ?? 'ago';
        return isRtl ? '$agoText $days $dayText' : '$days $dayText $agoText';
      }
    } catch (e) {
      return loc?.justNow ?? 'Just now';
    }
  }

  /// Returns whether a main chat case is considered completed based on a status string.
  bool _isCompletedStatus(String? raw) {
    if (raw == null) return false;
    final s = raw.trim();
    if (s.isEmpty) return false;
    final lower = s.toLowerCase();
    // English statuses used by the mobile app
    if (lower == 'completed') return true;
    // Arabic variants (backend/custom)
    if (s.contains('مكتمل') || s.contains('مكتملة') || s.contains('تمت')) return true;
    return false;
  }

  bool _isCompletedMainChatStatus(String? raw) {
    if (raw == null) return false;
    final s = raw.trim();
    if (s.isEmpty) return false;
    final lower = s.toLowerCase();
    if (lower == 'completed') return true;
    if (s.contains('مكتمل') || s.contains('مكتملة') || s.contains('تمت')) return true;
    return false;
  }

  bool _hasAnyReportData(Map<String, dynamic> data) {
    bool has(String key) {
      final v = data[key];
      if (v == null) return false;
      final s = v.toString().trim();
      return s.isNotEmpty;
    }

    // If any of these exist, we consider it "has data from the report"
    return has('chief_complaint') ||
        has('severity') ||
        has('recommendation') ||
        has('report') ||
        has('exam') ||
        has('interventions') ||
        has('name1') ||
        has('age') ||
        has('gender') ||
        has('nationality') ||
        has('n_id') ||
        has('onset') ||
        has('duration') ||
        has('associated_sx') ||
        has('allergies') ||
        has('medications') ||
        has('past_history') ||
        has('blood_pressure') ||
        has('heart_rate') ||
        has('respiratory_rate') ||
        has('spo2') ||
        has('temperature') ||
        has('gcs') ||
        has('pain');
  }

  Future<void> _openRegisteredCase(Map<String, dynamic> case_) async {
    final caseName = (case_['name'] as String?) ?? '';
    if (caseName.isEmpty) return;

    final rawStatus = (case_['status'] as String?) ?? (case_['case_status'] as String?);
    final isCompleted = _isCompletedMainChatStatus(rawStatus);

    if (isCompleted) {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ViewCaseDetailsScreen(caseName: caseName),
        ),
      );
      if (mounted) {
        await _loadCases();
      }
      return;
    }

    // Draft: load full record to decide where to resume
    try {
      final resp = await _client.getMainChatByName(caseName);
      final record =
          (resp['data'] is Map<String, dynamic>) ? (resp['data'] as Map<String, dynamic>) : resp;

      final name1 = record['name1']?.toString().trim();
      final hasName1 = name1 != null && name1.isNotEmpty;
      final hasReportData = _hasAnyReportData(record);
      final reportCaseName = record['report_case'] as String?;

      if (!mounted) return;

      // شرط المستخدم: إذا كان name1 فاضي -> لا تفتح شاشة الحقول، رجّعه لشاشة البداية
      if (hasReportData && hasName1) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RegisterCaseFieldsScreen(
              transcripts: const [],
              formDraft: MainChatPayload.fromPartial(record),
              mainChatName: caseName,
              backToStartOnPop: true,
            ),
          ),
        );
        if (mounted) {
          await _loadCases();
        }
        return;
      }

      // No report data yet: go to start screen to begin recording for same report case
      String? description = record['chief_complaint'] as String?;
      if ((description == null || description.trim().isEmpty) &&
          reportCaseName != null &&
          reportCaseName.isNotEmpty) {
        try {
          final rc = await _client.getReportCaseByName(reportCaseName);
          final d = rc['description'];
          if (d != null) description = d.toString();
        } catch (_) {
          // ignore
        }
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RegisterCaseStartScreen(
            description: description,
            reportCase: reportCaseName,
            mainChatName: caseName,
          ),
        ),
      );
      if (mounted) {
        await _loadCases();
      }
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc?.failedToLoadCases ?? 'Failed to load case.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  List<Map<String, dynamic>> get _filteredCases {
    final cases = _selectedType == 'reported' ? _reportCases : _mainChatCases;
    if (_searchQuery.isEmpty) {
      return cases;
    }
    return cases.where((case_) {
      final name = (case_['name'] as String? ?? '').toLowerCase();
      final description = (case_['description'] as String? ?? case_['chief_complaint'] as String? ?? '').toLowerCase();
      final name1 = (case_['name1'] as String? ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || description.contains(query) || name1.contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _client.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Text(
                      loc?.history ?? 'History',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              // Search and Filter
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: loc?.searchCase ?? 'Search Case',
                            hintStyle: TextStyle(color: Colors.grey[600]),
                            prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: Icon(Icons.filter_list, color: Colors.grey[700]),
                        onPressed: () {
                          // TODO: Implement filter
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // Case Type Toggle
              if (_roleProfile != 'Report Case')
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedType = 'registered';
                            });
                            _loadCases();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _selectedType == 'registered' 
                                  ? const Color(0xFF8EC9E4) 
                                  : Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              loc?.registeredCases ?? 'Registered Cases',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _selectedType == 'registered' 
                                    ? Colors.white 
                                    : Colors.black87,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedType = 'reported';
                            });
                            _loadCases();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _selectedType == 'reported' 
                                  ? const Color(0xFF8EC9E4) 
                                  : Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              loc?.reportedCases ?? 'Reported Cases',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _selectedType == 'reported' 
                                    ? Colors.white 
                                    : Colors.black87,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              // Cases List
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _bannerError != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                _bannerError!,
                                style: const TextStyle(color: Colors.red),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : _filteredCases.isEmpty
                            ? Center(
                                child: Text(
                                  loc?.noCasesFound ?? 'No cases found',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: _filteredCases.length,
                                itemBuilder: (context, index) {
                                  final case_ = _filteredCases[index];
                                  final caseName = case_['name'] as String? ?? '';
                                  final loc = AppLocalizations.of(context);
                                  final timeAgo = _formatTimeAgo(case_['creation'] as String?, loc, context);
                                  final latitude = case_['latitude'] as num?;
                                  final longitude = case_['longitude'] as num?;
                                  final chiefComplaint = case_['chief_complaint'] as String? ?? '';
                                  final name1 = case_['name1'] as String? ?? '';
                                  final displayText = _selectedType == 'registered' 
                                      ? (chiefComplaint.isNotEmpty ? chiefComplaint : (name1.isNotEmpty ? name1 : caseName))
                                      : (case_['description'] as String? ?? caseName);

                                  // Show status badge only for registered (Main Chat) cases
                                  final rawStatus = _selectedType == 'registered'
                                      ? (case_['status'] as String? ?? case_['case_status'] as String?)
                                      : null;
                                  final showStatusBadge =
                                      _selectedType == 'registered' && rawStatus != null && rawStatus.trim().isNotEmpty;
                                  final isCompleted = _isCompletedStatus(rawStatus);
                                  final statusLabel = isCompleted
                                      ? (loc?.completedStatus ?? 'Completed')
                                      : (loc?.draftStatus ?? 'Draft');
                                  
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      title: Text(
                                        displayText,
                                        style: const TextStyle(
                                          color: Color(0xFF8EC9E4),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          timeAgo,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      trailing: _selectedType == 'registered'
                                          ? Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (showStatusBadge) ...[
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: isCompleted
                                                          ? Colors.green.withOpacity(0.15)
                                                          : Colors.orange.withOpacity(0.15),
                                                      borderRadius: BorderRadius.circular(999),
                                                    ),
                                                    child: Text(
                                                      statusLabel,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w700,
                                                        color: isCompleted ? Colors.green[800] : Colors.orange[800],
                                                    ),
                                                  ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                ],
                                                GestureDetector(
                                                  onTap: () {
                                                    _openRegisteredCase(case_);
                                              },
                                              child: Container(
                                                width: 32,
                                                height: 32,
                                                decoration: const BoxDecoration(
                                                  color: Colors.white,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.arrow_forward_ios,
                                                  color: Color(0xFF8EC9E4),
                                                  size: 16,
                                                ),
                                              ),
                                                ),
                                              ],
                                            )
                                          : latitude != null && longitude != null
                                              ? GestureDetector(
                                                  onTap: () async {
                                                    final url = Uri.parse(
                                                      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude'
                                                    );
                                                    if (await canLaunchUrl(url)) {
                                                      await launchUrl(url, mode: LaunchMode.externalApplication);
                                                    }
                                                  },
                                                  child: Container(
                                                    width: 32,
                                                    height: 32,
                                                    decoration: const BoxDecoration(
                                                      color: Colors.white,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                      Icons.arrow_forward_ios,
                                                      color: Color(0xFF8EC9E4),
                                                      size: 16,
                                                    ),
                                                  ),
                                                )
                                              : null,
                                      onTap: () async {
                                        if (_selectedType == 'registered') {
                                          _openRegisteredCase(case_);
                                        } else {
                                          await Navigator.of(context).push(
                                                MaterialPageRoute(
                                              builder: (_) => ViewReportedCaseScreen(
                                                reportCaseName: caseName,
                                                  ),
                                                ),
                                              );
                                          if (mounted) {
                                            await _loadCases();
                                          }
                                            }
                                      },
                                    ),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Content widget for MainScreen - just an alias
class HistoryScreenContent extends HistoryScreen {
  const HistoryScreenContent({super.key});
}

