import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../utils/error_translator.dart';
// No longer need to import home_screen
import 'history_screen.dart';
import 'register_case_start_screen.dart';
import 'settings_screen.dart';

const String kFrappeBaseUrl = 'http://mubeen.wowdigital.sa';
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
    
    final client = FrappeClient(baseUrl: kFrappeBaseUrl)..setAuthToken(token);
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
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }
    } catch (e) {
      // Silently fail - distance calculation will show N/A
    }
  }

  Future<void> _loadCases() async {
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
      final cases = await _client!.getReportCases();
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
        _bannerError = loc?.failedToLoadCasesCheckConnection ?? 'Failed to load cases. Please check your internet connection and try again.';
        _loading = false;
      });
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

  String _calculateDistance(double? caseLat, double? caseLon) {
    if (_currentPosition == null || caseLat == null || caseLon == null) {
      return 'N/A';
    }
    
    try {
      double distanceInMeters = Geolocator.distanceBetween(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        caseLat,
        caseLon,
      );
      
      if (distanceInMeters < 1000) {
        return '${distanceInMeters.toStringAsFixed(0)} m';
      } else {
        double distanceInKm = distanceInMeters / 1000;
        return '${distanceInKm.toStringAsFixed(1)} km';
      }
    } catch (e) {
      return 'N/A';
    }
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
              // Cases List
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                        : _bannerError != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _bannerError!,
                                    style: const TextStyle(color: Colors.red),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: () {
                                      _loadCases();
                                    },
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
                            ),
                          )
                        : _reportCases.isEmpty
                            ? Center(
                                child: Text(
                                  loc?.noCasesFound ?? 'No cases found',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: _reportCases.length,
                                itemBuilder: (context, index) {
                                  final case_ = _reportCases[index];
                                  final description = case_['description'] as String? ?? '';
                                  final latitude = (case_['latitude'] as num?)?.toDouble();
                                  final longitude = (case_['longitude'] as num?)?.toDouble();
                                  final distance = _calculateDistance(latitude, longitude);
                                  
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
                                        child: Text(
                                          distance,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 13,
                                          ),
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
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => RegisterCaseStartScreen(
                                              description: description,
                                              reportCase: case_['name'] as String?,
                                            ),
                                          ),
                                        );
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

