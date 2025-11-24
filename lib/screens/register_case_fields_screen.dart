import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/main_chat_payload.dart';
import '../services/frappe_client.dart';
import '../services/realtime_client.dart';
import '../utils/error_translator.dart';
// No longer need to import home_screen
import 'history_screen.dart';
import 'settings_screen.dart';

const String kFrappeBaseUrl = 'http://mubeen.wowdigital.sa';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class RegisterCaseFieldsScreen extends StatefulWidget {
  final List<TranscriptEntry> transcripts;
  final MainChatPayload formDraft;

  const RegisterCaseFieldsScreen({
    super.key,
    required this.transcripts,
    required this.formDraft,
  });

  @override
  State<RegisterCaseFieldsScreen> createState() => _RegisterCaseFieldsScreenState();
}

class _RegisterCaseFieldsScreenState extends State<RegisterCaseFieldsScreen> {
  FrappeClient? _frappeClient;
  bool _isSaving = false;
  String? _lastError;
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
  int _selectedIndex = 0;
  
  // Report case data
  double? _reportCaseLatitude;
  double? _reportCaseLongitude;
  String? _reportCaseDate;
  String? _reportCaseTime;
  bool _loadingReportCase = false;
  
  // ID Image
  File? _idImage;
  final ImagePicker _imagePicker = ImagePicker();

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
        // ignore decode errors
      }
    }

    if (!mounted) return;
    setState(() {
      _frappeClient = client;
    });
    
    // Load report case data after client is ready
    _loadReportCaseData();
  }

  Future<void> _loadReportCaseData() async {
    final reportCaseId = widget.formDraft.reportCase;
    if (reportCaseId == null || reportCaseId.isEmpty) {
      return;
    }

    final client = _frappeClient;
    if (client == null) {
      return;
    }

    setState(() {
      _loadingReportCase = true;
    });

    try {
      final cases = await client.getReportCases();
      final reportCase = cases.firstWhere(
        (case_) => case_['name'] == reportCaseId,
        orElse: () => <String, dynamic>{},
      );

      if (reportCase.isNotEmpty) {
        final latitude = (reportCase['latitude'] as num?)?.toDouble();
        final longitude = (reportCase['longitude'] as num?)?.toDouble();
        final creation = reportCase['creation'] as String?;
        
        if (latitude != null && longitude != null) {
          setState(() {
            _reportCaseLatitude = latitude;
            _reportCaseLongitude = longitude;
          });
        }
        
        if (creation != null) {
          try {
            final dateTime = DateTime.parse(creation);
            setState(() {
              _reportCaseDate = '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
              _reportCaseTime = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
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

  Future<void> _pickIdImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      
      if (pickedFile != null) {
        setState(() {
          _idImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleSaveCase() async {
    final client = _frappeClient;
    if (client == null) {
      setState(() {
        _lastError = 'يجب تسجيل الدخول أولاً قبل حفظ الحالة.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _lastError = null;
    });

    try {
      // Set register_by from current user
      final currentUser = client.currentUser;
      if (currentUser != null && currentUser['name'] != null) {
        widget.formDraft.registerBy = currentUser['name'] as String;
      }
      
      final data = widget.formDraft.toJson();
      
      // Add audio transcript
      if (widget.transcripts.isNotEmpty) {
        final transcriptList = widget.transcripts.map((entry) => {
          'speaker': entry.speaker,
          'text': entry.text,
          if (entry.translated != null) 'translated': entry.translated,
        }).toList();
        data['audio_transcript'] = jsonEncode(transcriptList);
      }
      
      // Add ID image if available
      if (_idImage != null) {
        try {
          final imageBytes = await _idImage!.readAsBytes();
          final base64Image = base64Encode(imageBytes);
          data['id_image_data'] = base64Image;
          data['id_image_filename'] = 'id_image_${DateTime.now().millisecondsSinceEpoch}.jpg';
        } catch (e) {
          // Ignore image encoding errors
        }
      }
      
      final response = await client.saveMobileMainChat(data);
      final name = (response['name'] as String?) ?? '';

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            name.isNotEmpty ? 'تم حفظ الحالة برقم $name.' : 'تم حفظ الحالة بنجاح.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF8EC9E4),
        ),
      );

      // Navigate back to home
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _lastError = translateErrorMessage(e.message, loc);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lastError = 'فشل حفظ الحالة. حاول مرة أخرى.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.formDraft.toJson();
    final chiefComplaint = data['chief_complaint'] ?? 'No chief complaint available.';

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
          const Spacer(),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.edit, size: 20, color: Colors.black87),
                onPressed: () {
                  // TODO: Edit functionality
                },
              ),
              IconButton(
                icon: const Icon(Icons.download, size: 20, color: Colors.black87),
                onPressed: () {
                  // TODO: Download functionality
                },
              ),
            ],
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
      height: 148,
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
        const SizedBox(height: 12),
        // ID Image Section
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppLocalizations.of(context)?.idImage ?? 'ID Image',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickIdImage,
                      icon: const Icon(Icons.camera_alt, size: 18),
                      label: Text(AppLocalizations.of(context)?.takePhoto ?? 'Take Photo'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF8EC9E4),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: _idImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          _idImage!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      )
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.perm_identity,
                              size: 48,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppLocalizations.of(context)?.noIdImage ?? 'No ID Image',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_frappeClient != null)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save_outlined, size: 20),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8EC9E4),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: !_isSaving ? _handleSaveCase : null,
              label: Text(
                _isSaving ? 'جاري الحفظ...' : 'حفظ الحالة',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (_lastError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _lastError!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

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
        const SizedBox(height: 16),
        if (_frappeClient != null)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save_outlined, size: 20),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8EC9E4),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: !_isSaving ? _handleSaveCase : null,
              label: Text(
                _isSaving ? 'جاري الحفظ...' : 'حفظ الحالة',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (_lastError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _lastError!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  // Audio Transcript Tab Content
  Widget _buildAudioTranscriptContent() {
    if (widget.transcripts.isEmpty) {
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
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.transcripts.length,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemBuilder: (context, index) {
              final entry = widget.transcripts[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.speaker.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.text,
                      style: const TextStyle(fontSize: 14, color: Colors.black87),
                    ),
                    if (entry.translated != null && entry.translated!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        entry.translated!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF0F766E),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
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
        _buildField('Date', _reportCaseDate ?? data['date']),
        _buildField('Time', _reportCaseTime ?? data['time']),
        _buildField('Caller Phone', data['caller_phone']),
        _buildField('Location', data['location']),
        _buildField('Case Code', data['case_code'] ?? 'N/A'),
        _buildField('Case Type', data['case_type'] ?? data['case_category']),
        _buildField('Case Severity', data['severity']),
        _buildField('Mechanism', data['mechanism'] ?? 'N/A'),
      ],
    );
  }

  // Severity & Actions Content
  Widget _buildSeverityContent(Map<String, String> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('Severity', data['severity']),
        _buildField('Recommendation', data['recommendation']),
        _buildField('Reasoning', data['reasoning'] ?? 'N/A'),
      ],
    );
  }

  // Patient Information Content
  Widget _buildPatientInfoContent(Map<String, String> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('Name', data['name1']),
        _buildField('Gender', data['gender']),
        _buildField('Age', data['age']),
        _buildField('Nationality', data['nationality']),
        _buildField('ID', data['n_id']),
      ],
    );
  }

  // History Content
  Widget _buildHistoryContent(Map<String, String> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('Onset', data['onset']),
        _buildField('Duration', data['duration']),
        _buildField('Associated Sx', data['associated_sx'] ?? 'N/A'),
        _buildField('Allergies', data['allergies']),
        _buildField('Medications', data['medications']),
        _buildField('Past History', data['past_history']),
        _buildField('Last Meal', data['last_meal'] ?? 'N/A'),
        _buildField('Events', data['events'] ?? 'N/A'),
      ],
    );
  }

  // Vital Signs Content
  Widget _buildVitalSignsContent(Map<String, String> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('BP (Sys/Dia)', data['blood_pressure']),
        _buildField('Heart Rate', data['heart_rate']),
        _buildField('Resp Rate', data['respiratory_rate']),
        _buildField('SpO2', data['spo2'] != null ? '${data['spo2']}%' : null),
        _buildField('Temperature', data['temperature'] != null ? '${data['temperature']}°C' : null),
        _buildField('GCS', data['gcs']),
        _buildField('Pain (0-10)', data['pain'] ?? 'N/A'),
      ],
    );
  }

  // Exam Findings Content
  Widget _buildExamFindingsContent(Map<String, String> data) {
    final findings = data['exam'] ?? data['exam_findings'] ?? data['report'] ?? 'N/A';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          findings,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // Interventions Content
  Widget _buildInterventionsContent(Map<String, String> data) {
    final interventionsText = data['interventions'] ?? 
        data['administer_fluids'] ?? 
        data['monitor_vital_signs'] ?? 
        'N/A';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          interventionsText,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildField(String label, String? value) {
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

  Widget _buildFieldRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              ': ${value ?? 'N/A'}',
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
