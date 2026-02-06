/**
 * @Screen Purpose:
 *   Comprehensive case registration form screen with three tabs: Case Details, Medical Report,
 *   and Audio Transcript. Allows paramedics to review, edit, and complete case information
 *   extracted from audio recording. Supports manual editing, report generation, and case saving.
 * 
 * @Called by:
 *   - RegisterCaseRecordingScreen: After recording session with transcripts and form draft
 *   - HistoryScreen: When editing an existing case
 *   - RegisterCaseStartScreen: When navigating back from fields screen
 * 
 * @Calls:
 *   - RegisterCaseStartScreen: When navigating back (if backToStartOnPop is true)
 * 
 * @Important Functionalities:
 *   - Three-tab interface: Case Details, Medical Report, Audio Transcript
 *   - Form field editing (all case information fields)
 *   - Auto-populated fields from audio transcription
 *   - Report case data loading and display
 *   - Location display on map
 *   - Expandable sections for organized data display
 *   - Medical report generation
 *   - Case saving to server
 *   - Draft saving to SharedPreferences
 *   - Form validation
 *   - Edit mode toggle
 *   - Error handling and loading states
 *   - Success navigation after save
 */
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:image_picker/image_picker.dart'; // Hidden for now
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/main_chat_payload.dart';
import '../services/frappe_client.dart';
import '../services/realtime_client.dart';
import '../utils/error_translator.dart';
import '../config/app_config.dart';
import 'register_case_start_screen.dart';
// No longer need to import home_screen
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';
String _draftMainChatKeyForReportCase(String reportCaseName) => 'draft_main_chat_name_$reportCaseName';

class RegisterCaseFieldsScreen extends StatefulWidget {
  final List<TranscriptEntry> transcripts;
  final MainChatPayload formDraft;
  final String? mainChatName;
  final bool backToStartOnPop;

  const RegisterCaseFieldsScreen({
    super.key,
    required this.transcripts,
    required this.formDraft,
    this.mainChatName,
    this.backToStartOnPop = false,
  });

  @override
  State<RegisterCaseFieldsScreen> createState() => _RegisterCaseFieldsScreenState();
}

class _RegisterCaseFieldsScreenState extends State<RegisterCaseFieldsScreen> {
  FrappeClient? _frappeClient;
  bool _isSaving = false;
  String? _lastError;
  bool _isGeneratingReport = false;
  String? _reportGenError;
  String? _mainChatName;
  bool _isHandlingBack = false;
  static const List<String> _severityOptions = ['ECHO', 'DELTA', 'BRAVO', 'CHARLIE', 'ALPHA'];
  static const List<String> _genderOptions = ['Male', 'Female'];
  static const List<String> _recommendationOptions = ['Transfer to hospital', 'Treat on site'];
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
  
  // Editing mode
  bool _isEditing = false;
  late MainChatPayload _editableFormDraft;
  
  // Report case data
  double? _reportCaseLatitude;
  double? _reportCaseLongitude;
  String? _reportCaseDate;
  String? _reportCaseTime;
  bool _loadingReportCase = false;
  String? _reportCaseDescription;
  String? _reportCaseName; // Case Code
  String? _reportCaseType;
  String? _reportCaseSeverity;
  String? _reportCaseCallerPhone;
  
  // ID Image - hidden for now
  File? _idImage;
  // final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // Create editable copy of formDraft
    final data = widget.formDraft.toJson();
    _editableFormDraft = MainChatPayload.fromPartial(data);
    // Ensure date, time, and location are preserved from formDraft
    if (widget.formDraft.date != null && widget.formDraft.date!.isNotEmpty) {
      _editableFormDraft.date = widget.formDraft.date;
    }
    if (widget.formDraft.time != null && widget.formDraft.time!.isNotEmpty) {
      _editableFormDraft.time = widget.formDraft.time;
    }
    if (widget.formDraft.location != null && widget.formDraft.location!.isNotEmpty) {
      _editableFormDraft.location = widget.formDraft.location;
    }
    _mainChatName = widget.mainChatName;
    _initFrappeClient();
  }

  Future<void> _initFrappeClient() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);

    if (token == null || token.isEmpty) {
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
    
    // Load report case data after client is ready
    _loadReportCaseData();

    // If we already have a main chat name, attempt to load existing draft values.
    if (_mainChatName != null && _mainChatName!.isNotEmpty) {
      await _loadExistingMainChatDraft(_mainChatName!);
    }

    // Generate medical report from conversation after client is ready
    _generateMedicalReportFromConversation();
  }

  Future<void> _loadExistingMainChatDraft(String name) async {
    final client = _frappeClient;
    if (client == null) return;
    try {
      final data = await client.getMainChatByName(name);
      _editableFormDraft.mergePartial(data);
      // Keep report_case if present in the saved draft
      final rc = data['report_case'];
      if (rc is String && rc.isNotEmpty) {
        _editableFormDraft.reportCase = rc;
      }
    } catch (e) {
      // Non-fatal: continue without blocking UI.
      debugPrint('Failed to load existing main chat draft: $e');
    }
  }

  Future<String?> _ensureDraftMainChat() async {
    final client = _frappeClient;
    final reportCaseName = widget.formDraft.reportCase;
    if (client == null) return null;
    if (reportCaseName == null || reportCaseName.isEmpty) return null;

    // Prefer state value
    if (_mainChatName != null && _mainChatName!.isNotEmpty) return _mainChatName;

    // Try SharedPreferences mapping
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_draftMainChatKeyForReportCase(reportCaseName));
      if (cached != null && cached.isNotEmpty) {
        _mainChatName = cached;
        return cached;
      }
    } catch (_) {
      // ignore
    }

    // Create empty draft record linked to report_case
    try {
      final currentUser = client.currentUser;
      final nameValue = currentUser?['name'];
      final registerBy = nameValue is String ? nameValue : null;

      final payload = <String, dynamic>{
        'report_case': reportCaseName,
        'status': 'Draft',
      };
      if (registerBy != null && registerBy.isNotEmpty) {
        payload['register_by'] = registerBy;
      }

      final resp = await client.saveMobileMainChat(payload);
      final name = (resp['name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) {
        _mainChatName = name;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_draftMainChatKeyForReportCase(reportCaseName), name);
        } catch (_) {
          // ignore
        }
        return name;
      }
    } catch (e) {
      debugPrint('Failed to create draft main chat: $e');
    }

    return null;
  }

  Map<String, dynamic> _buildAudioTranscriptForSave() {
    if (widget.transcripts.isEmpty) return {};
    final buffer = StringBuffer();
    for (final entry in widget.transcripts) {
      final speakerName = entry.speaker == 'paramedic'
          ? 'Paramedic'
          : entry.speaker == 'patient'
              ? 'Patient'
              : entry.speaker == 'assistant'
                  ? 'Assistant'
                  : entry.speaker;

      buffer.writeln('$speakerName:');
      buffer.writeln(entry.text);
      if (entry.translated != null && entry.translated!.isNotEmpty) {
        buffer.writeln(entry.translated);
      }
      buffer.writeln();
    }
    return {'audio_transcript': buffer.toString().trim()};
  }

  Future<String?> _saveMainChatDraft({required String status}) async {
    final client = _frappeClient;
    if (client == null) return null;

    // Ensure report_case is set
    if (widget.formDraft.reportCase != null && widget.formDraft.reportCase!.isNotEmpty) {
      _editableFormDraft.reportCase = widget.formDraft.reportCase;
    }

    // Set register_by from current user
    final currentUser = client.currentUser;
    if (currentUser != null && currentUser['name'] != null) {
      _editableFormDraft.registerBy = currentUser['name'] as String;
    }

    // Ensure date/time/location from report case if available
    if (_reportCaseDate != null && _reportCaseDate!.isNotEmpty) {
      _editableFormDraft.date = _reportCaseDate;
    }
    if (_reportCaseTime != null && _reportCaseTime!.isNotEmpty) {
      _editableFormDraft.time = _reportCaseTime;
    }
    if (_reportCaseLatitude != null && _reportCaseLongitude != null) {
      _editableFormDraft.location =
          '${_reportCaseLatitude!.toStringAsFixed(6)}, ${_reportCaseLongitude!.toStringAsFixed(6)}';
    }

    final data = <String, dynamic>{..._editableFormDraft.toJson()};
    data.addAll(_buildAudioTranscriptForSave());
    data['status'] = status;

    final draftName = await _ensureDraftMainChat();
    if (draftName != null && draftName.isNotEmpty) {
      data['name'] = draftName;
    }

    final resp = await client.saveMobileMainChat(data);
    final savedName = (resp['name'] as String?)?.trim();
    if (savedName != null && savedName.isNotEmpty) {
      _mainChatName = savedName;
      final reportCaseName = widget.formDraft.reportCase;
      if (reportCaseName != null && reportCaseName.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_draftMainChatKeyForReportCase(reportCaseName), savedName);
        } catch (_) {
          // ignore
        }
      }
      return savedName;
    }
    return draftName;
  }

  Future<void> _generateMedicalReportFromConversation() async {
    if (_isGeneratingReport) return;
    final client = _frappeClient;
    if (client == null) return;
    if (widget.transcripts.isEmpty) return;

    setState(() {
      _isGeneratingReport = true;
      _reportGenError = null;
    });

    // Build conversation text: each line per turn, speaker then content (preferring translation).
    final buffer = StringBuffer();
    for (final entry in widget.transcripts) {
      final speaker = entry.speaker;
      final text = entry.text.trim();
      final line = '$speaker: $text';
      buffer.writeln(line);
    }
    final conversationText = buffer.toString().trim();
    if (conversationText.isEmpty) {
      setState(() {
        _isGeneratingReport = false;
      });
      return;
    }

    try {
      final report = await client.extractMedicalReportFromConversation(
        conversationText: conversationText,
      );

      // Response shape: { message: { status, report: { ...nested } } }
      final root = report['message'] ?? report;
      final reportData = root is Map<String, dynamic> ? (root['report'] ?? root) : report;
      Map<String, dynamic>? mapOf(String key) {
        final v = reportData is Map<String, dynamic> ? reportData[key] : null;
        return v is Map<String, dynamic> ? v : null;
      }
      String? strOf(Map<String, dynamic>? map, String key) {
        if (map == null) return null;
        final v = map[key];
        if (v == null) return null;
        final s = v.toString().trim();
        return s.isEmpty ? null : s;
      }
      String? listJoin(Map<String, dynamic>? map, String key) {
        final v = map?[key];
        if (v is List) {
          return v.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).join('، ');
        }
        return null;
      }

      final severityBlock = mapOf('severity_and_action');
      final patientInfo = mapOf('patient_info');
      final history = mapOf('history_sample');
      final vitals = mapOf('vitals');

      // Helper to set editable fields safely
      String? getStr(String key) {
        final v = reportData is Map<String, dynamic> ? reportData[key] : null;
        if (v == null) return null;
        final s = v.toString().trim();
        return s.isEmpty ? null : s;
      }

      void setField(void Function(String) apply, String? value) {
        if (value != null && value.isNotEmpty) {
          apply(value);
        }
      }

      setState(() {
        // Top-level
        setField((v) => _editableFormDraft.chiefComplaint = v, getStr('chief_complaint'));
        setField((v) => _editableFormDraft.report = v, getStr('report'));
        // Severity
        setField((v) => _editableFormDraft.severity = v, strOf(severityBlock, 'severity'));
        setField((v) => _editableFormDraft.recommendation = v, strOf(severityBlock, 'recommendation'));
        setField((v) => _editableFormDraft.report = v, strOf(severityBlock, 'reasoning') ?? getStr('report'));
        // Patient info
        setField((v) => _editableFormDraft.name1 = v, strOf(patientInfo, 'name'));
        setField((v) => _editableFormDraft.gender = v, strOf(patientInfo, 'gender'));
        setField((v) => _editableFormDraft.age = v, strOf(patientInfo, 'age'));
        setField((v) => _editableFormDraft.nationality = v, strOf(patientInfo, 'nationality'));
        setField((v) => _editableFormDraft.nationalId = v, strOf(patientInfo, 'id'));
        // History
        setField((v) => _editableFormDraft.onset = v, strOf(history, 'onset'));
        setField((v) => _editableFormDraft.duration = v, strOf(history, 'duration'));
        setField((v) => _editableFormDraft.associatedSx = v, strOf(history, 'associated_symptoms'));
        setField((v) => _editableFormDraft.allergies = v, strOf(history, 'allergies'));
        setField((v) => _editableFormDraft.medications = v, strOf(history, 'medications'));
        setField((v) => _editableFormDraft.pastHistory = v, strOf(history, 'past_history'));
        setField((v) => _editableFormDraft.lastMeal = v, strOf(history, 'last_meal'));
        setField((v) => _editableFormDraft.events = v, strOf(history, 'events'));
        // Vitals
        setField((v) => _editableFormDraft.bloodPressure = v, strOf(vitals, 'blood_pressure'));
        setField((v) => _editableFormDraft.heartRate = v, strOf(vitals, 'heart_rate'));
        setField((v) => _editableFormDraft.respiratoryRate = v, strOf(vitals, 'resp_rate'));
        setField((v) => _editableFormDraft.spo2 = v, strOf(vitals, 'spo2'));
        setField((v) => _editableFormDraft.temperature = v, strOf(vitals, 'temperature'));
        setField((v) => _editableFormDraft.gcs = v, strOf(vitals, 'gcs'));
        setField((v) => _editableFormDraft.pain = v, strOf(vitals, 'pain'));
        // Exam / interventions
        setField((v) => _editableFormDraft.exam = v, getStr('exam_findings'));
        setField((v) => _editableFormDraft.interventions = v, getStr('interventions'));
        setField((v) => _editableFormDraft.interventions = v,
            listJoin(reportData is Map<String, dynamic> ? reportData : null, 'interventions'));
      });

      // Save generated fields immediately to the same draft record (so it's not lost if user exits)
      await _saveMainChatDraft(status: 'Draft');
    } on FrappeAuthException catch (e) {
      setState(() {
        _reportGenError = e.message;
      });
    } catch (e) {
      setState(() {
        _reportGenError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingReport = false;
        });
      }
    }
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
      // Use getReportCaseByName to get the specific report case regardless of status
      final reportCase = await client.getReportCaseByName(reportCaseId);

      if (reportCase.isNotEmpty) {
        final latitude = (reportCase['latitude'] as num?)?.toDouble();
        final longitude = (reportCase['longitude'] as num?)?.toDouble();
        final creation = reportCase['creation'] as String?;
        final description = reportCase['description'] as String?;
        final name = reportCase['name'] as String?;
        final caseType = reportCase['case_type'] as String?;
        final caseSeverity = reportCase['case_severity'] as String?;
        final reporterPhone = reportCase['reporter_phone'] as String?;

        if (latitude != null && longitude != null) {
          setState(() {
            _reportCaseLatitude = latitude;
            _reportCaseLongitude = longitude;
          });
        }

        if (creation != null) {
          try {
            final dateTime = DateTime.parse(creation);
            final dateStr =
                '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
            final timeStr =
                '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
            setState(() {
              _reportCaseDate = dateStr;
              _reportCaseTime = timeStr;
            });
            // Also update editableFormDraft with date and time from report case
            _editableFormDraft.date = dateStr;
            _editableFormDraft.time = timeStr;
          } catch (_) {
            // Ignore date parsing errors
          }
        }

        // Use Report Case description as default chief complaint if available
        if (description != null && description.isNotEmpty) {
          setState(() {
            _reportCaseDescription = description;
          });
          if (_editableFormDraft.chiefComplaint == null ||
              _editableFormDraft.chiefComplaint!.isEmpty) {
            _editableFormDraft.chiefComplaint = description;
          }
        }

        // Store other report case fields
        setState(() {
          _reportCaseName = name;
          _reportCaseType = caseType;
          _reportCaseSeverity = caseSeverity;
          _reportCaseCallerPhone = reporterPhone;
        });
        
        // Debug: Print values to verify
        debugPrint('Report Case Data Loaded:');
        debugPrint('  Name: $name');
        debugPrint('  Case Type: $caseType');
        debugPrint('  Case Severity: $caseSeverity');
        debugPrint('  Reporter Phone: $reporterPhone');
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

  // ID Image picker - hidden for now
  // Future<void> _pickIdImage() async {
  //   if (!mounted) return;
  //   
  //   try {
  //     final XFile? pickedFile = await _imagePicker.pickImage(
  //       source: ImageSource.camera,
  //       maxWidth: 800,
  //       maxHeight: 800,
  //       imageQuality: 85,
  //     );
  //     
  //     if (!mounted) return;
  //     
  //     if (pickedFile != null) {
  //       setState(() {
  //         _idImage = File(pickedFile.path);
  //       });
  //     }
  //   } catch (e) {
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Error picking image: $e'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }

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
        _editableFormDraft.registerBy = currentUser['name'] as String;
      }
      
      // Ensure report_case is set from formDraft if available
      if (widget.formDraft.reportCase != null && widget.formDraft.reportCase!.isNotEmpty) {
        _editableFormDraft.reportCase = widget.formDraft.reportCase;
      }
      
      // Ensure date and time are set from report case if available
      if (_reportCaseDate != null && _reportCaseDate!.isNotEmpty) {
        _editableFormDraft.date = _reportCaseDate;
      }
      if (_reportCaseTime != null && _reportCaseTime!.isNotEmpty) {
        _editableFormDraft.time = _reportCaseTime;
      }
      
      // Ensure location is set - prioritize coordinates from report case
      if (_reportCaseLatitude != null && _reportCaseLongitude != null) {
        // Save coordinates in location field as "latitude, longitude"
        _editableFormDraft.location = '${_reportCaseLatitude!.toStringAsFixed(6)}, ${_reportCaseLongitude!.toStringAsFixed(6)}';
      } else if (_editableFormDraft.location == null || _editableFormDraft.location!.isEmpty) {
        // Fallback to location from formDraft if coordinates not available
        if (widget.formDraft.location != null && widget.formDraft.location!.isNotEmpty) {
          _editableFormDraft.location = widget.formDraft.location;
        }
      }
      
      // Also ensure date and time from formDraft if not set from report case
      if ((_editableFormDraft.date == null || _editableFormDraft.date!.isEmpty) && 
          widget.formDraft.date != null && widget.formDraft.date!.isNotEmpty) {
        _editableFormDraft.date = widget.formDraft.date;
      }
      if ((_editableFormDraft.time == null || _editableFormDraft.time!.isEmpty) && 
          widget.formDraft.time != null && widget.formDraft.time!.isNotEmpty) {
        _editableFormDraft.time = widget.formDraft.time;
      }
      
      // Use editable form draft for saving
      final editableData = <String, dynamic>{..._editableFormDraft.toJson()};

      // Ensure we update the existing draft record and mark it completed
      final draftName = await _ensureDraftMainChat();
      if (draftName != null && draftName.isNotEmpty) {
        editableData['name'] = draftName;
      }
      editableData['status'] = 'Completed';
      
      // Add audio transcript - format as readable text
      if (widget.transcripts.isNotEmpty) {
        final buffer = StringBuffer();
        for (final entry in widget.transcripts) {
          // Capitalize speaker name
          final speakerName = entry.speaker == 'paramedic' 
              ? 'Paramedic' 
              : entry.speaker == 'patient' 
                  ? 'Patient' 
                  : entry.speaker == 'assistant'
                      ? 'Assistant'
                      : entry.speaker;
          
          buffer.writeln('$speakerName:');
          buffer.writeln(entry.text);
          if (entry.translated != null && entry.translated!.isNotEmpty) {
            buffer.writeln(entry.translated);
          }
          buffer.writeln(); // Empty line between entries
        }
        editableData['audio_transcript'] = buffer.toString().trim();
      }
      
      // Save case (Completed)
      final response = await client.saveMobileMainChat(editableData);
      final name = (response['name'] as String?) ?? '';
      if (name.isNotEmpty) {
        _mainChatName = name;
      }
      
      // Update report case status to "تمت المعالجة" after saving
      if (widget.formDraft.reportCase != null && widget.formDraft.reportCase!.isNotEmpty) {
        try {
          await client.updateReportCaseStatus(
            reportCaseName: widget.formDraft.reportCase!,
            status: 'تمت المعالجة',
          );
        } catch (e) {
          debugPrint('Error updating report case status to Completed: $e');
          // Don't fail the whole save if status update fails
        }
      }

      // Clear local draft mapping after successful completion
      final reportCaseName = widget.formDraft.reportCase;
      if (reportCaseName != null && reportCaseName.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_draftMainChatKeyForReportCase(reportCaseName));
        } catch (_) {
          // ignore
        }
      }
      
      // Save ID image separately after case is saved (like Settings screen)
      if (_idImage != null && name.isNotEmpty) {
        try {
          final imageBytes = await _idImage!.readAsBytes();
          // Check image size (limit to 2MB to avoid server issues)
          if (imageBytes.length > 2 * 1024 * 1024) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('صورة الهوية كبيرة جداً. يرجى اختيار صورة أصغر من 2 ميجابايت.'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          } else {
            final base64Image = base64Encode(imageBytes);
            final filename = 'id_image_${DateTime.now().millisecondsSinceEpoch}.jpg';
            await client.updateMainChatIdImage(
              mainChatName: name,
              filename: filename,
              base64Data: base64Image,
            );
          }
        } catch (e) {
          debugPrint('Error uploading ID image: $e');
          // Don't fail the whole save if image upload fails
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('تم حفظ الحالة لكن فشل رفع صورة الهوية: $e'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      }

      if (!mounted) return;
      
      // Show success dialog like report_case_screen
      _showSuccessDialog(name);
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _lastError = translateErrorMessage(e.message, loc);
      });
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      // Show actual error message for debugging, or fallback to generic message
      final errorMessage = e.toString();
      debugPrint('Error saving case: $errorMessage');
      setState(() {
        _lastError = loc?.unableToSaveCase ?? 'فشل حفظ الحالة. حاول مرة أخرى.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showSuccessDialog(String caseName) {
    final loc = AppLocalizations.of(context);
    final message = loc?.caseSavedSuccessfully ?? 'Case saved successfully';
    
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9FD18C),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );

    // Auto close after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pop(); // Close dialog
        // Navigate back to home after dialog closes
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
  }

  Future<void> _handleBackPressed() async {
    if (_isHandlingBack) return;
    _isHandlingBack = true;
    try {
      final reportCaseName = widget.formDraft.reportCase;
      final description = (_editableFormDraft.chiefComplaint?.trim().isNotEmpty == true)
          ? _editableFormDraft.chiefComplaint
          : widget.formDraft.chiefComplaint;

      // If this draft isn't linked to a report case, just go back normally.
      if (reportCaseName == null || reportCaseName.trim().isEmpty) {
        if (mounted) Navigator.of(context).pop();
        return;
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RegisterCaseStartScreen(
            description: description,
            reportCase: reportCaseName,
            mainChatName: widget.mainChatName,
          ),
        ),
      );
    } finally {
      _isHandlingBack = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _editableFormDraft.toJson();
    final chiefComplaint =
        data['chief_complaint'] ?? _reportCaseDescription ?? 'No chief complaint available.';

    final content = Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: Stack(
          children: [
            AbsorbPointer(
              absorbing: _isGeneratingReport,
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
            if (_isGeneratingReport) ...[
              // Barrier to block interaction
              Positioned.fill(
                child: Container(
                  color: Colors.black26,
                ),
              ),
              // Status card centered
              Positioned.fill(
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8EC9E4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppLocalizations.of(context)?.generatingReport ?? 'Generating report...',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (!widget.backToStartOnPop) return content;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (!didPop) {
          await _handleBackPressed();
        }
      },
      child: content,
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
          IconButton(
            icon: Icon(
              _isEditing ? Icons.check : Icons.edit,
              size: 20,
              color: Colors.black87,
            ),
            onPressed: () {
              setState(() {
                _isEditing = !_isEditing;
              });
            },
            tooltip: _isEditing ? 'حفظ التعديلات' : 'تعديل',
          ),
        ],
      ),
    );
  }

  Widget _buildChiefComplaintCard(String complaint) {
    final loc = AppLocalizations.of(context);
    // Use chief_complaint from report first, then fallback to description from report case
    final displayText = _editableFormDraft.chiefComplaint?.isNotEmpty == true
        ? _editableFormDraft.chiefComplaint!
        : (_reportCaseDescription ?? 
            (complaint != 'No chief complaint available.' ? complaint : 'No description available.'));
    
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
          // Always read-only - show description from report case
          Text(
            displayText,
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
        // Description field from report case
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
                child: Text(
                  AppLocalizations.of(context)?.description ?? 'Description',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Text(
                    _reportCaseDescription ?? 'N/A',
                    style: TextStyle(
                      fontSize: 14,
                      color: _reportCaseDescription != null ? Colors.black87 : Colors.grey[500],
                    ),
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
        if (_reportGenError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: Text(
              _reportGenError!,
              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
          ),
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
        // Date and Time in one row (50% each)
        Row(
          children: [
            Expanded(
              child: _buildReadOnlyField(AppLocalizations.of(context)?.date ?? 'Date', _reportCaseDate ?? 'N/A'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildReadOnlyField(AppLocalizations.of(context)?.time ?? 'Time', _reportCaseTime ?? 'N/A'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Case Code (name from report case)
        _buildReadOnlyField(AppLocalizations.of(context)?.caseCode ?? 'Case Code', _reportCaseName ?? 'N/A'),
        const SizedBox(height: 12),
        // Case Type (from report case, read-only)
        _buildReadOnlyField(AppLocalizations.of(context)?.caseType ?? 'Case Type', _reportCaseType ?? 'N/A'),
        const SizedBox(height: 12),
        // Case Severity (from report case, read-only)
        _buildReadOnlyField(AppLocalizations.of(context)?.caseSeverity ?? 'Case Severity', _reportCaseSeverity ?? 'N/A'),
        const SizedBox(height: 12),
        // Caller Phone (from report case, read-only)
        _buildReadOnlyField(AppLocalizations.of(context)?.reporterPhoneNumber ?? 'Caller Phone', _reportCaseCallerPhone ?? 'N/A'),
      ],
    );
  }
  
  // Helper method to build read-only fields (not editable)
  Widget _buildReadOnlyField(String label, String value) {
    return Column(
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
            value,
            style: TextStyle(
              fontSize: 14,
              color: value != 'N/A' ? Colors.black87 : Colors.grey[500],
            ),
          ),
        ),
      ],
    );
  }

  // Severity & Actions Content
  Widget _buildSeverityContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField(
          loc?.severity ?? 'Severity',
          data['severity'],
          fieldKey: 'severity',
          options: _severityOptions,
        ),
        _buildField(
          loc?.recommendation ?? 'Recommendation',
          data['recommendation'],
          fieldKey: 'recommendation',
          options: _recommendationOptions,
        ),
        _buildField(loc?.reasoning ?? 'Reasoning', data['reasoning'] ?? 'N/A'),
      ],
    );
  }

  // Patient Information Content
  Widget _buildPatientInfoContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField(loc?.fullName ?? 'Full Name', data['name1'], fieldKey: 'name1'),
        _buildField(
          loc?.gender ?? 'Gender',
          data['gender'],
          fieldKey: 'gender',
          options: _genderOptions,
        ),
        _buildField(loc?.age ?? 'Age', data['age'], fieldKey: 'age'),
        _buildField(loc?.nationality ?? 'Nationality', data['nationality'], fieldKey: 'nationality'),
        _buildField(loc?.nationalId ?? 'National ID', data['n_id'], fieldKey: 'n_id'),
      ],
    );
  }

  // History Content
  Widget _buildHistoryContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField(loc?.onset ?? 'Onset', data['onset'], fieldKey: 'onset'),
        _buildField(loc?.duration ?? 'Duration', data['duration'], fieldKey: 'duration'),
        _buildField(loc?.associatedSymptoms ?? 'Associated symptoms', data['associated_sx'] ?? 'N/A', fieldKey: 'associated_sx'),
        _buildField(loc?.allergies ?? 'Allergies', data['allergies'], fieldKey: 'allergies'),
        _buildField(loc?.medications ?? 'Medications', data['medications'], fieldKey: 'medications'),
        _buildField(loc?.pastHistory ?? 'Past history', data['past_history'], fieldKey: 'past_history'),
        _buildField(loc?.lastMeal ?? 'Last meal', data['last_meal'] ?? 'N/A', fieldKey: 'last_meal'),
        _buildField(loc?.events ?? 'Events', data['events'] ?? 'N/A', fieldKey: 'events'),
      ],
    );
  }

  // Vital Signs Content
  Widget _buildVitalSignsContent(Map<String, String> data) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField(loc?.bloodPressure ?? 'BP (Sys/Dia)', data['blood_pressure'], fieldKey: 'blood_pressure'),
        _buildField(loc?.heartRate ?? 'Heart rate', data['heart_rate'], fieldKey: 'heart_rate'),
        _buildField(loc?.respiratoryRate ?? 'Respiratory rate', data['respiratory_rate'], fieldKey: 'respiratory_rate'),
        _buildField(loc?.spo2 ?? 'SpO\u2082', data['spo2'] != null ? '${data['spo2']}%' : null, fieldKey: 'spo2', displayValue: data['spo2']),
        _buildField(loc?.temperature ?? 'Temperature', data['temperature'] != null ? '${data['temperature']}°C' : null, fieldKey: 'temperature', displayValue: data['temperature']),
        _buildField(loc?.gcs ?? 'GCS', data['gcs'], fieldKey: 'gcs'),
        _buildField(loc?.painScore ?? 'Pain (0-10)', data['pain'] ?? 'N/A', fieldKey: 'pain'),
      ],
    );
  }

  // Exam Findings Content
  Widget _buildExamFindingsContent(Map<String, String> data) {
    final findings = data['exam'] ?? data['exam_findings'] ?? data['report'] ?? 'N/A';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isEditing)
          TextFormField(
            initialValue: findings != 'N/A' ? findings : '',
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF8EC9E4), width: 2),
              ),
            ),
            style: const TextStyle(fontSize: 14, color: Colors.black87),
            maxLines: 5,
            onChanged: (newValue) {
              _editableFormDraft.exam = newValue;
              _editableFormDraft.report = newValue;
            },
          )
        else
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
        if (_isEditing)
          TextFormField(
            initialValue: interventionsText != 'N/A' ? interventionsText : '',
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF8EC9E4), width: 2),
              ),
            ),
            style: const TextStyle(fontSize: 14, color: Colors.black87),
            maxLines: 5,
            onChanged: (newValue) {
              _editableFormDraft.interventions = newValue;
            },
          )
        else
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

  Widget _buildField(String label, String? value,
      {String? fieldKey, String? displayValue, List<String>? options}) {
    // Use displayValue for editing (without units), value for display (with units)
    final editValue = displayValue ?? value;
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
          _isEditing && fieldKey != null
              ? (options != null
                  ? DropdownButtonFormField<String>(
                      value: options.contains(editValue) ? editValue : options.first,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFF8EC9E4), width: 2),
                        ),
                      ),
                      items: options
                          .map((opt) => DropdownMenuItem<String>(
                                value: opt,
                                child: Text(opt),
                              ))
                          .toList(),
                      onChanged: (newValue) {
                        if (newValue != null) {
                          _updateField(fieldKey, newValue);
                          setState(() {});
                        }
                      },
                    )
                  : TextFormField(
                  initialValue: editValue,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF8EC9E4), width: 2),
                    ),
                  ),
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                  onChanged: (newValue) {
                    _updateField(fieldKey, newValue);
                  },
                    ))
              : Container(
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

  void _updateField(String fieldKey, String value) {
    switch (fieldKey) {
      case 'name1':
        _editableFormDraft.name1 = value;
        break;
      case 'age':
        _editableFormDraft.age = value;
        break;
      case 'gender':
        _editableFormDraft.gender = value;
        break;
      case 'nationality':
        _editableFormDraft.nationality = value;
        break;
      case 'n_id':
        _editableFormDraft.nationalId = value;
        break;
      case 'date':
        _editableFormDraft.date = value;
        break;
      case 'time':
        _editableFormDraft.time = value;
        break;
      case 'caller_phone':
        _editableFormDraft.callerPhone = value;
        break;
      case 'location':
        _editableFormDraft.location = value;
        break;
      case 'case_code':
        _editableFormDraft.caseCode = value;
        break;
      case 'case_type':
        _editableFormDraft.caseType = value;
        break;
      case 'case_category':
        _editableFormDraft.caseCategory = value;
        break;
      case 'severity':
        _editableFormDraft.severity = value;
        break;
      case 'mechanism':
        _editableFormDraft.mechanism = value;
        break;
      case 'chief_complaint':
        _editableFormDraft.chiefComplaint = value;
        break;
      case 'onset':
        _editableFormDraft.onset = value;
        break;
      case 'duration':
        _editableFormDraft.duration = value;
        break;
      case 'associated_sx':
        _editableFormDraft.associatedSx = value;
        break;
      case 'allergies':
        _editableFormDraft.allergies = value;
        break;
      case 'medications':
        _editableFormDraft.medications = value;
        break;
      case 'past_history':
        _editableFormDraft.pastHistory = value;
        break;
      case 'last_meal':
        _editableFormDraft.lastMeal = value;
        break;
      case 'events':
        _editableFormDraft.events = value;
        break;
      case 'blood_pressure':
        _editableFormDraft.bloodPressure = value;
        break;
      case 'heart_rate':
        _editableFormDraft.heartRate = value;
        break;
      case 'respiratory_rate':
        _editableFormDraft.respiratoryRate = value;
        break;
      case 'spo2':
        _editableFormDraft.spo2 = value;
        break;
      case 'temperature':
        _editableFormDraft.temperature = value;
        break;
      case 'gcs':
        _editableFormDraft.gcs = value;
        break;
      case 'pain':
        _editableFormDraft.pain = value;
        break;
      case 'exam':
        _editableFormDraft.exam = value;
        break;
      case 'interventions':
        _editableFormDraft.interventions = value;
        break;
      case 'recommendation':
        _editableFormDraft.recommendation = value;
        break;
      case 'report':
        _editableFormDraft.report = value;
        break;
    }
  }

}
