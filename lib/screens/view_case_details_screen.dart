/**
 * @Screen Purpose:
 *   Detailed view screen for registered cases (Main Chat cases). Displays comprehensive case
 *   information in three tabs: Case Details, Medical Report, and Audio Transcript. Shows
 *   location on map, report case information, and all case data in organized expandable sections.
 * 
 * @Called by:
 *   - HistoryScreen: When user taps on a registered case (Main Chat case)
 * 
 * @Calls:
 *   - (No navigation to other screens - read-only view)
 * 
 * @Important Functionalities:
 *   - Three-tab interface: Case Details, Medical Report, Audio Transcript
 *   - Case data loading from server by case name
 *   - Report case information loading and display
 *   - Location display on Google Maps
 *   - Expandable sections for organized data display
 *   - Read-only view of all case information
 *   - Error handling and loading states
 *   - Authentication validation
 *   - Date/time formatting
 *   - Map marker placement
 */
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../config/app_config.dart';
import '../utils/error_translator.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class ViewCaseDetailsScreen extends StatefulWidget {
  final String caseName;

  const ViewCaseDetailsScreen({
    super.key,
    required this.caseName,
  });

  @override
  State<ViewCaseDetailsScreen> createState() => _ViewCaseDetailsScreenState();
}

class _ViewCaseDetailsScreenState extends State<ViewCaseDetailsScreen> {
  FrappeClient? _frappeClient;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _caseData;
  int _selectedTab = 0; // 0: Case Details, 1: Medical Report, 2: Audio Transcript
  Map<String, bool> _expandedSections = {
    'scene_details': true,
    'severity': false,
    'patient_info': true,
    'history': false,
    'vital_signs': false,
    'exam_findings': false,
    'interventions': false,
  };

  // Report case data
  double? _reportCaseLatitude;
  double? _reportCaseLongitude;
  String? _reportCaseDate;
  String? _reportCaseTime;
  bool _loadingReportCase = false;

  @override
  void initState() {
    super.initState();
    _initFrappeClient();
  }

  Future<void> _initFrappeClient() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);

    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'You are not logged in.';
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
        // ignore decode errors
      }
    }

    if (!mounted) return;
    setState(() {
      _frappeClient = client;
    });

    await _loadCaseData();
  }

  Future<void> _loadCaseData() async {
    if (_frappeClient == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _frappeClient!.getMainChatByName(widget.caseName);
      final data = response['data'] as Map<String, dynamic>?;
      
      if (!mounted) return;
      
      if (data != null) {
        setState(() {
          _caseData = data;
          _loading = false;
        });
        
        // Try to extract coordinates from location field first
        final locationStr = data['location'] as String?;
        if (locationStr != null && locationStr.isNotEmpty) {
          _parseLocationFromString(locationStr);
        }
        
        // Extract date and time from Main Chat creation if available
        final creation = data['creation'] as String?;
        if (creation != null) {
          try {
            final dateTime = DateTime.parse(creation);
            final dateStr = '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
            final timeStr = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
            setState(() {
              _reportCaseDate = dateStr;
              _reportCaseTime = timeStr;
            });
          } catch (_) {
            // Ignore date parsing errors
          }
        }
        
        // Load report case data if available (for coordinates and date/time as fallback)
        final reportCaseId = data['report_case'] as String?;
        if (reportCaseId != null && reportCaseId.isNotEmpty) {
          _loadReportCaseData(reportCaseId);
        }
      } else {
        setState(() {
          _error = 'Case data not found.';
          _loading = false;
        });
      }
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _error = translateErrorMessage(e.message, loc);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load case data.';
        _loading = false;
      });
    }
  }

  Future<void> _loadReportCaseData(String reportCaseId) async {
    if (_frappeClient == null) return;

    setState(() {
      _loadingReportCase = true;
    });

    try {
      final cases = await _frappeClient!.getReportCases();
      final reportCase = cases.firstWhere(
        (case_) => case_['name'] == reportCaseId,
        orElse: () => <String, dynamic>{},
      );

      if (reportCase.isNotEmpty) {
        final latitude = (reportCase['latitude'] as num?)?.toDouble();
        final longitude = (reportCase['longitude'] as num?)?.toDouble();
        final creation = reportCase['creation'] as String?;

        // Only set coordinates if not already set from location field
        if (latitude != null && longitude != null && 
            (_reportCaseLatitude == null || _reportCaseLongitude == null)) {
          setState(() {
            _reportCaseLatitude = latitude;
            _reportCaseLongitude = longitude;
          });
        }

        // Only set date/time if not already set from Main Chat creation
        if (creation != null && (_reportCaseDate == null || _reportCaseTime == null)) {
          try {
            final dateTime = DateTime.parse(creation);
            final dateStr = '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
            final timeStr = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
            setState(() {
              _reportCaseDate = dateStr;
              _reportCaseTime = timeStr;
            });
          } catch (_) {
            // Ignore date parsing errors
          }
        }
      }
    } catch (e) {
      // Ignore errors, just don't show map
    } finally {
      if (mounted) {
        setState(() {
          _loadingReportCase = false;
        });
      }
    }
  }

  void _parseLocationFromString(String locationStr) {
    try {
      // Try to parse "latitude, longitude" format
      final parts = locationStr.split(',');
      if (parts.length >= 2) {
        final lat = double.tryParse(parts[0].trim());
        final lon = double.tryParse(parts[1].trim());
        if (lat != null && lon != null) {
          setState(() {
            _reportCaseLatitude = lat;
            _reportCaseLongitude = lon;
          });
        }
      }
    } catch (e) {
      // Ignore parsing errors
    }
  }

  String? _getFieldValue(String fieldName) {
    if (_caseData == null) return null;
    final value = _caseData![fieldName];
    if (value == null) return null;
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_error != null || _caseData == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _error ?? 'Case not found',
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final chiefComplaint = _getFieldValue('chief_complaint') ?? 'No chief complaint available.';
    final data = Map<String, String>.fromEntries(
      _caseData!.entries.map((e) => MapEntry(e.key, e.value?.toString() ?? '')),
    );

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),
              // Chief Complaint Card
              _buildChiefComplaintCard(chiefComplaint),
              // Navigation Tabs
              _buildNavigationTabs(),
              // Content based on selected tab
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _selectedTab == 0
                      ? _buildCaseDetailsContent(data)
                      : _selectedTab == 1
                          ? _buildMedicalReportContent(data)
                          : _buildAudioTranscriptContent(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final loc = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            loc?.medicalReport ?? 'Medical Report',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChiefComplaintCard(String complaint) {
    final loc = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(left: 16, bottom: 12),
      width: 370,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8EC9E4), Color(0xFF6BB3D3)],
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc?.chiefComplaint ?? 'Chief Complaint',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            complaint,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationTabs() {
    final loc = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildTab(loc?.caseDetails ?? 'Case Details', 0),
          const SizedBox(width: 8),
          _buildTab(loc?.medicalReportTab ?? 'Medical Report', 1),
          const SizedBox(width: 8),
          _buildTab(loc?.audioTranscript ?? 'Audio Transcript', 2),
        ],
      ),
    );
  }

  Widget _buildTab(String label, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF8EC9E4) : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.grey[700],
            ),
          ),
        ),
      ),
    );
  }

  // Case Details Tab Content
  Widget _buildCaseDetailsContent(Map<String, String> data) {
    return Column(
      children: [
        _buildExpandableSection(
          AppLocalizations.of(context)?.sceneDetails ?? 'Scene Details',
          'scene_details',
          _buildSceneDetailsContent(data),
        ),
      ],
    );
  }

  // ID Image is hidden for now.

  // Medical Report Tab Content
  Widget _buildMedicalReportContent(Map<String, String> data) {
    return Column(
      children: [
        _buildExpandableSection(
          AppLocalizations.of(context)?.severityAndActions ?? 'Severity & Actions',
          'severity',
          _buildSeverityContent(data),
        ),
        const SizedBox(height: 12),
        _buildExpandableSection(
          AppLocalizations.of(context)?.patientInformation ?? 'Patient Information',
          'patient_info',
          _buildPatientInfoContent(data),
        ),
        const SizedBox(height: 12),
        _buildExpandableSection(
          AppLocalizations.of(context)?.history ?? 'History',
          'history',
          _buildHistoryContent(data),
        ),
        const SizedBox(height: 12),
        _buildExpandableSection(
          AppLocalizations.of(context)?.vitalSigns ?? 'Vital Signs',
          'vital_signs',
          _buildVitalSignsContent(data),
        ),
        const SizedBox(height: 12),
        _buildExpandableSection(
          AppLocalizations.of(context)?.examFindings ?? 'Exam Findings',
          'exam_findings',
          _buildExamFindingsContent(data),
        ),
        const SizedBox(height: 12),
        _buildExpandableSection(
          AppLocalizations.of(context)?.interventions ?? 'Interventions',
          'interventions',
          _buildInterventionsContent(data),
        ),
      ],
    );
  }

  // Audio Transcript Tab Content
  Widget _buildAudioTranscriptContent() {
    final audioTranscript = _getFieldValue('audio_transcript');
    if (audioTranscript == null || audioTranscript.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            AppLocalizations.of(context)?.noTranscriptsAvailable ?? 'No transcripts available.',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              AppLocalizations.of(context)?.audioTranscript ?? 'Audio Transcript',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              audioTranscript,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableSection(String title, String key, Widget content) {
    final isExpanded = _expandedSections[key] ?? false;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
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
              isExpanded ? Icons.expand_less : Icons.expand_more,
              color: Colors.black87,
            ),
            onTap: () {
              setState(() {
                _expandedSections[key] = !isExpanded;
              });
            },
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: content,
            ),
        ],
      ),
    );
  }

  // Scene Details Content
  Widget _buildSceneDetailsContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Map Location
        Container(
          height: 200,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _reportCaseLatitude != null && _reportCaseLongitude != null
                ? GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(_reportCaseLatitude!, _reportCaseLongitude!),
                      zoom: 15,
                    ),
                    markers: {
                      Marker(
                        markerId: const MarkerId('case_location'),
                        position: LatLng(_reportCaseLatitude!, _reportCaseLongitude!),
                        infoWindow: const InfoWindow(
                          title: 'Case Location',
                        ),
                      ),
                    },
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    myLocationButtonEnabled: false,
                  )
                : _loadingReportCase
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : const Center(
                        child: Text(
                          'Map Location\n(No location data available)',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
          ),
        ),
        const SizedBox(height: 16),
        _buildReadOnlyField(loc?.date ?? 'Date', _reportCaseDate ?? data['date']),
        _buildReadOnlyField(loc?.time ?? 'Time', _reportCaseTime ?? data['time']),
        _buildReadOnlyField(loc?.callerPhone ?? (loc?.reporterPhoneNumber ?? 'Caller Phone'), data['caller_phone']),
        _buildReadOnlyField(loc?.location ?? 'Location', data['location']),
        _buildReadOnlyField(loc?.caseCode ?? 'Case Code', data['case_code'] ?? 'N/A'),
        _buildReadOnlyField(loc?.caseType ?? 'Case Type', data['case_type']),
        _buildReadOnlyField(loc?.caseSeverity ?? 'Case Severity', data['case_severity']),
        _buildReadOnlyField(loc?.mechanism ?? 'Mechanism', data['mechanism'] ?? 'N/A'),
      ],
    );
  }

  // Severity & Actions Content
  Widget _buildSeverityContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReadOnlyField(loc?.severity ?? 'Severity', data['severity']),
        _buildReadOnlyField(loc?.recommendation ?? 'Recommendation', data['recommendation']),
        _buildReadOnlyField(loc?.reasoning ?? 'Reasoning', data['reasoning'] ?? 'N/A'),
      ],
    );
  }

  // Patient Information Content
  Widget _buildPatientInfoContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReadOnlyField(loc?.fullName ?? 'Full Name', data['name1']),
        _buildReadOnlyField(loc?.gender ?? 'Gender', data['gender']),
        _buildReadOnlyField(loc?.age ?? 'Age', data['age']),
        _buildReadOnlyField(loc?.nationality ?? 'Nationality', data['nationality']),
        _buildReadOnlyField(loc?.nationalId ?? 'National ID', data['n_id']),
      ],
    );
  }

  // History Content
  Widget _buildHistoryContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReadOnlyField(loc?.onset ?? 'Onset', data['onset']),
        _buildReadOnlyField(loc?.duration ?? 'Duration', data['duration']),
        _buildReadOnlyField(loc?.associatedSymptoms ?? 'Associated symptoms', data['associated_sx'] ?? 'N/A'),
        _buildReadOnlyField(loc?.allergies ?? 'Allergies', data['allergies']),
        _buildReadOnlyField(loc?.medications ?? 'Medications', data['medications']),
        _buildReadOnlyField(loc?.pastHistory ?? 'Past history', data['past_history']),
        _buildReadOnlyField(loc?.lastMeal ?? 'Last meal', data['last_meal'] ?? 'N/A'),
        _buildReadOnlyField(loc?.events ?? 'Events', data['events'] ?? 'N/A'),
      ],
    );
  }

  // Vital Signs Content
  Widget _buildVitalSignsContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReadOnlyField(loc?.bloodPressure ?? 'BP (Sys/Dia)', data['blood_pressure']),
        _buildReadOnlyField(loc?.heartRate ?? 'Heart rate', data['heart_rate']),
        _buildReadOnlyField(loc?.respiratoryRate ?? 'Respiratory rate', data['respiratory_rate']),
        _buildReadOnlyField(loc?.spo2 ?? 'SpO\u2082', data['spo2'] != null ? '${data['spo2']}%' : null),
        _buildReadOnlyField(loc?.temperature ?? 'Temperature', data['temperature'] != null ? '${data['temperature']}°C' : null),
        _buildReadOnlyField(loc?.gcs ?? 'GCS', data['gcs']),
        _buildReadOnlyField(loc?.painScore ?? 'Pain (0-10)', data['pain'] ?? 'N/A'),
      ],
    );
  }

  // Exam Findings Content
  Widget _buildExamFindingsContent(Map<String, String> data) {
    final findings = data['exam'] ?? data['exam_findings'] ?? data['report'] ?? 'N/A';
    return Text(
      findings,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.black87,
        height: 1.5,
      ),
    );
  }

  // Interventions Content
  Widget _buildInterventionsContent(Map<String, String> data) {
    final interventionsText = data['interventions'] ??
        data['administer_fluids'] ??
        data['monitor_vital_signs'] ??
        'N/A';
    return Text(
      interventionsText,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Text(
              value ?? 'N/A',
              style: TextStyle(
                fontSize: 14,
                color: value != null ? Colors.black87 : Colors.grey[500],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

