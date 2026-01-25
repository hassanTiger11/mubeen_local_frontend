import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../config/app_config.dart';
import '../utils/error_translator.dart';
// No longer need to import home_screen
import 'register_case_start_screen.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class RegisterCaseListScreen extends StatefulWidget {
  const RegisterCaseListScreen({super.key});

  @override
  State<RegisterCaseListScreen> createState() => _RegisterCaseListScreenState();
}

class _RegisterCaseListScreenState extends State<RegisterCaseListScreen> {
  FrappeClient? _client;
  bool _loading = true;
  String? _bannerError;
  List<Map<String, dynamic>> _reportCases = [];
  Position? _currentPosition;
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
        setState(() {
          _loading = false;
          _bannerError = 'You are not logged in.';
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
        }
      } catch (_) {
        // ignore JSON errors
      }
    }
    
    await _getCurrentLocation();
    
    setState(() {
      _client = client;
    });
    
    // Load cases after client is set
    if (mounted) {
      await _loadCases();
    }
  }

  Future<void> _getCurrentLocation() async {
    // #region agent log
    final locStartTime = DateTime.now().millisecondsSinceEpoch;
    try {
      final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
      await logFile.writeAsString('{"id":"log_${locStartTime}_o","timestamp":$locStartTime,"location":"register_case_list_screen.dart:73","message":"_getCurrentLocation entry","data":{"hypothesisId":"E","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
    } catch (_) {}
    // #endregion
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // #region agent log
        final locEndTime = DateTime.now().millisecondsSinceEpoch;
        try {
          final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
          await logFile.writeAsString('{"id":"log_${locEndTime}_p","timestamp":$locEndTime,"location":"register_case_list_screen.dart:77","message":"_getCurrentLocation exit - service disabled","data":{"hypothesisId":"E","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
        } catch (_) {}
        // #endregion
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // #region agent log
          final locEndTime = DateTime.now().millisecondsSinceEpoch;
          try {
            final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
            await logFile.writeAsString('{"id":"log_${locEndTime}_q","timestamp":$locEndTime,"location":"register_case_list_screen.dart:84","message":"_getCurrentLocation exit - permission denied","data":{"hypothesisId":"E","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
          } catch (_) {}
          // #endregion
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // #region agent log
        final locEndTime = DateTime.now().millisecondsSinceEpoch;
        try {
          final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
          await logFile.writeAsString('{"id":"log_${locEndTime}_r","timestamp":$locEndTime,"location":"register_case_list_screen.dart:88","message":"_getCurrentLocation exit - permission denied forever","data":{"hypothesisId":"E","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
        } catch (_) {}
        // #endregion
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      // #region agent log
      final locEndTime = DateTime.now().millisecondsSinceEpoch;
      final locDuration = locEndTime - locStartTime;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        await logFile.writeAsString('{"id":"log_${locEndTime}_s","timestamp":$locEndTime,"location":"register_case_list_screen.dart:92","message":"_getCurrentLocation exit success","data":{"hypothesisId":"E","runId":"run1","sessionId":"debug-session","locDurationMs":$locDuration}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }
    } catch (e) {
      // #region agent log
      final locEndTime = DateTime.now().millisecondsSinceEpoch;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        final errorStr = e.toString().replaceAll('"', '\\"');
        await logFile.writeAsString('{"id":"log_${locEndTime}_t","timestamp":$locEndTime,"location":"register_case_list_screen.dart:101","message":"_getCurrentLocation exit error","data":{"hypothesisId":"E","runId":"run1","sessionId":"debug-session","error":"$errorStr"}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
      // Silently fail - distance calculation will show N/A
    }
  }

  Future<void> _loadCases() async {
    // #region agent log
    final loadStartTime = DateTime.now().millisecondsSinceEpoch;
    try {
      final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
      await logFile.writeAsString('{"id":"log_${loadStartTime}_i","timestamp":$loadStartTime,"location":"register_case_list_screen.dart:151","message":"_loadCases entry","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
    } catch (_) {}
    // #endregion
    if (_client == null) {
      final loc = AppLocalizations.of(context);
      setState(() {
        _loading = false;
        _bannerError = loc?.clientNotInitialized ?? 'Client not initialized.';
      });
      return;
    }
    
    setState(() {
      _loading = true;
      _bannerError = null;
    });
    
    try {
      // #region agent log
      final beforeGetAllTime = DateTime.now().millisecondsSinceEpoch;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        await logFile.writeAsString('{"id":"log_${beforeGetAllTime}_j","timestamp":$beforeGetAllTime,"location":"register_case_list_screen.dart:168","message":"Before getAllReportCases call","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session"}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
      // Use getAllReportCases to show all available cases (not filtered by user)
      final cases = await _client!.getAllReportCases();
      // #region agent log
      final afterGetAllTime = DateTime.now().millisecondsSinceEpoch;
      final getAllDuration = afterGetAllTime - beforeGetAllTime;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        await logFile.writeAsString('{"id":"log_${afterGetAllTime}_k","timestamp":$afterGetAllTime,"location":"register_case_list_screen.dart:169","message":"After getAllReportCases call","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","getAllDurationMs":$getAllDuration,"casesCount":${cases.length}}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
      if (!mounted) return;
      setState(() {
        _reportCases = cases;
        _sortCasesByDistance(); // ترتيب الحالات حسب المسافة
        _loading = false;
      });
      // #region agent log
      final loadEndTime = DateTime.now().millisecondsSinceEpoch;
      final totalLoadDuration = loadEndTime - loadStartTime;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        await logFile.writeAsString('{"id":"log_${loadEndTime}_l","timestamp":$loadEndTime,"location":"register_case_list_screen.dart:174","message":"_loadCases exit success","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","totalLoadDurationMs":$totalLoadDuration}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = translateErrorMessage(e.message, loc);
        _loading = false;
      });
      // #region agent log
      final errorTime = DateTime.now().millisecondsSinceEpoch;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        final errorStr = e.message.replaceAll('"', '\\"');
        await logFile.writeAsString('{"id":"log_${errorTime}_m","timestamp":$errorTime,"location":"register_case_list_screen.dart:175","message":"_loadCases exit error","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","error":"$errorStr"}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _bannerError = loc?.failedToLoadCasesCheckConnection ?? 'Failed to load cases. Please check your internet connection and try again.';
        _loading = false;
      });
      // #region agent log
      final errorTime = DateTime.now().millisecondsSinceEpoch;
      try {
        final logFile = File(r'c:\Users\hsnnm\dev\mubeen\Mubeen-Flutter-App\.cursor\debug.log');
        final errorStr = e.toString().replaceAll('"', '\\"');
        await logFile.writeAsString('{"id":"log_${errorTime}_n","timestamp":$errorTime,"location":"register_case_list_screen.dart:182","message":"_loadCases exit exception","data":{"hypothesisId":"A","runId":"run1","sessionId":"debug-session","error":"$errorStr"}}\n', mode: FileMode.append);
      } catch (_) {}
      // #endregion
    }
  }

  String _truncateDescription(String? description) {
    if (description == null || description.isEmpty) {
      return 'No description';
    }
    if (description.length <= 100) {
      return description;
    }
    return '${description.substring(0, 100)}...';
  }

  double? _getDistanceInMeters(double? caseLat, double? caseLon) {
    if (_currentPosition == null || caseLat == null || caseLon == null) {
      return null;
    }
    
    try {
      return Geolocator.distanceBetween(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        caseLat,
        caseLon,
      );
    } catch (e) {
      return null;
    }
  }

  String _calculateDistance(double? caseLat, double? caseLon) {
    final distanceInMeters = _getDistanceInMeters(caseLat, caseLon);
    if (distanceInMeters == null) {
      return 'N/A';
    }
    
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toStringAsFixed(0)} m';
    } else {
      double distanceInKm = distanceInMeters / 1000;
      return '${distanceInKm.toStringAsFixed(1)} km';
    }
  }

  void _sortCasesByDistance() {
    if (_currentPosition == null) {
      return; // لا يمكن الترتيب بدون موقع المستخدم
    }
    
    _reportCases.sort((a, b) {
      final latA = (a['latitude'] as num?)?.toDouble();
      final lonA = (a['longitude'] as num?)?.toDouble();
      final latB = (b['latitude'] as num?)?.toDouble();
      final lonB = (b['longitude'] as num?)?.toDouble();
      
      final distanceA = _getDistanceInMeters(latA, lonA);
      final distanceB = _getDistanceInMeters(latB, lonB);
      
      // الحالات بدون موقع تذهب للنهاية
      if (distanceA == null && distanceB == null) return 0;
      if (distanceA == null) return 1;
      if (distanceB == null) return -1;
      
      // ترتيب تصاعدي (الأقرب أولاً)
      return distanceA.compareTo(distanceB);
    });
  }

  Future<void> _openGoogleMaps(double? lat, double? lon) async {
    final loc = AppLocalizations.of(context);
    if (lat == null || lon == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc?.locationNotAvailable ?? 'Location not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lon');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(loc?.couldNotOpenGoogleMaps ?? 'Could not open Google Maps'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _client?.dispose();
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
                      loc?.registerCase ?? 'Register Case',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              // Cases List with pull-to-refresh
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadCases,
                  child: _buildBodyContent(loc),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBodyContent(AppLocalizations? loc) {
    if (_loading) {
      // Need a scrollable widget for RefreshIndicator
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 200),
          Center(child: CircularProgressIndicator()),
          SizedBox(height: 200),
        ],
      );
    }

    if (_bannerError != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
        children: [
          Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _bannerError!,
                                    style: const TextStyle(color: Colors.red),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                onPressed: _loadCases,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF8EC9E4),
                                    ),
                                    child: Text(
                                      loc?.retry ?? 'Retry',
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
        ],
      );
    }

    if (_reportCases.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 300,
            child: Center(
                                child: Text(
                                  loc?.noCasesFound ?? 'No cases found',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: _reportCases.length,
                                itemBuilder: (context, index) {
                                  final case_ = _reportCases[index];
                                  final description = case_['description'] as String? ?? '';
                                  final latitude = (case_['latitude'] as num?)?.toDouble();
                                  final longitude = (case_['longitude'] as num?)?.toDouble();
                                  final distance = _calculateDistance(latitude, longitude);
        final floor = case_['floor']?.toString();
                                  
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
                                        _truncateDescription(description),
                                        style: const TextStyle(
                                          color: Color(0xFF8EC9E4),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (floor != null && floor.isNotEmpty)
                    Text(
                      '${loc?.floor ?? 'Floor'}: $floor',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  Text(
                                          distance,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 13,
                                          ),
                  ),
                ],
                                        ),
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          GestureDetector(
                                            onTap: () => _openGoogleMaps(latitude, longitude),
                                            child: Container(
                                              width: 32,
                                              height: 32,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF8EC9E4),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.map,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      onTap: () async {
                                        final reportCaseName = case_['name'] as String?;
              // Confirm before accepting case
              final confirmed = await _showAcceptDialog();
              if (confirmed != true) return;
                                        
              // Navigate after confirmation
                                        if (mounted) {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => RegisterCaseStartScreen(
                                                description: description,
                                                reportCase: reportCaseName,
                                              ),
                                            ),
                                          );
                                        }
                                        
              // Update status in background
                                        if (reportCaseName != null && _client != null) {
                                          try {
                                            debugPrint('Updating report case $reportCaseName to تم قبول البلاغ');
                                            await _client!.updateReportCaseStatus(
                                              reportCaseName: reportCaseName,
                                              status: 'تم قبول البلاغ',
                                            );
                                            debugPrint('Successfully updated report case status');
                                            if (mounted) {
                                              await _loadCases();
                                            }
                                          } catch (e) {
                                            debugPrint('Error updating report case status: $e');
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text('خطأ في تحديث حالة البلاغ: $e'),
                                                  backgroundColor: Colors.orange,
                                                ),
                                              );
                                            }
                                          }
                                        }
                                      },
                                    ),
                                  );
                                },
    );
  }

  Future<bool?> _showAcceptDialog() {
    final loc = AppLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(loc?.registerCase ?? 'Register Case'),
        content: Text(loc?.confirmAcceptCase ?? 'Confirm accepting the case'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc?.cancel ?? 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8EC9E4),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc?.yes ?? 'Yes'),
          ),
        ],
      ),
    );
  }
}

