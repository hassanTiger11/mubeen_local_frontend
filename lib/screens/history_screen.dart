import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../utils/error_translator.dart';
// No longer need to import home_screen
// Removed unused import

const String kFrappeBaseUrl = 'http://mubeen.wowdigital.sa';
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
    
    final client = FrappeClient(baseUrl: kFrappeBaseUrl)..setAuthToken(token);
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
      // TODO: Load registered cases
      setState(() {
        _loading = false;
        _reportCases = [];
      });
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

  List<Map<String, dynamic>> get _filteredCases {
    if (_searchQuery.isEmpty) {
      return _reportCases;
    }
    return _reportCases.where((case_) {
      final name = (case_['name'] as String? ?? '').toLowerCase();
      final description = (case_['description'] as String? ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || description.contains(query);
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
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFF8EC9E4)],
          ),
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
                                        caseName,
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
                                      trailing: latitude != null && longitude != null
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

