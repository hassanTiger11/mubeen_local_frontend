/**
 * @Screen Purpose:
 *   Emergency case reporting screen for users to report medical emergencies. Can be accessed
 *   by both authenticated users and guests. Captures case details including type, severity,
 *   location (with map selection), description, floor, and reporter information.
 * 
 * @Called by:
 *   - HomeContentScreen: When user taps "Report Case" card
 *   - LoginScreen: When user taps "Report Case without Login" button
 * 
 * @Calls:
 *   - LoginScreen: When user needs to authenticate or when authentication fails
 * 
 * @Important Functionalities:
 *   - Case type selection from predefined list (38 types: Cardiac Arrest, Stroke, etc.)
 *   - Case severity selection (ECHO, DELTA, BRAVO, CHARLIE, ALPHA)
 *   - Location selection via Google Maps with address geocoding
 *   - Current location detection
 *   - Floor number input
 *   - Case description text field
 *   - Reporter name and phone (for guest users)
 *   - Draft saving to SharedPreferences (auto-save)
 *   - Form validation before submission
 *   - Works without authentication (guest mode)
 *   - Success dialog after case submission
 *   - Error handling with translated messages
 */
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../config/app_config.dart';
import '../utils/error_translator.dart';
import 'login_screen.dart';

class ReportCaseScreen extends StatefulWidget {
  const ReportCaseScreen({super.key});

  @override
  State<ReportCaseScreen> createState() => _ReportCaseScreenState();
}
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';
// Draft keys for temporary save
const String _kDraftDescription = 'report_case_draft_description';
const String _kDraftFloor = 'report_case_draft_floor';
const String _kDraftReporterName = 'report_case_draft_reporter_name';
const String _kDraftReporterPhone = 'report_case_draft_reporter_phone';
const String _kDraftCaseType = 'report_case_draft_case_type';
const String _kDraftCaseSeverity = 'report_case_draft_case_severity';
const String _kDraftLocationAddress = 'report_case_draft_location_address';
const String _kDraftLatitude = 'report_case_draft_latitude';
const String _kDraftLongitude = 'report_case_draft_longitude';

class _ReportCaseScreenState extends State<ReportCaseScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _floorController = TextEditingController();
  final TextEditingController _reporterNameController = TextEditingController();
  final TextEditingController _reporterPhoneController = TextEditingController();
  bool _hasLocation = false;
  Position? _selectedPosition;
  String? _locationAddress;
  String? _caseType;
  String? _caseSeverity;
  late FrappeClient _client;
  bool _isSubmitting = false;
  String? _bannerError;
  bool _isLoggedIn = false;
  
  // Case Type options
  static const List<String> _caseTypes = [
    'Airway Obstruction',
    'Anaphylaxis',
    'Asthma',
    'Behavioral Emergency',
    'Burn Injury',
    'Cardiac Arrest',
    'Chest Pain',
    'Acute Coronary Syndrome',
    'Diabetic Emergency',
    'Drowning',
    'Electrocution',
    'Environmental Emergency',
    'Heat Stroke',
    'Hypothermia',
    'Fracture',
    'Dislocation',
    'Gastrointestinal Bleeding',
    'Head Injury',
    'Hypoglycemia',
    'Obstetric Emergency',
    'Delivery',
    'Miscarriage',
    'Bleeding',
    'Poisoning',
    'Overdose',
    'Respiratory Distress',
    'Seizure',
    'Shock',
    'Spinal Injury',
    'Stroke',
    'CVA',
    'Trauma',
    'Blunt',
    'Penetrating',
    'Unconscious',
    'Altered Mental Status',
    'Urinary Retention',
    'Other',
  ];
  
  // Case Severity options
  static const List<String> _caseSeverities = [
    'ECHO',
    'DELTA',
    'BRAVO',
    'CHARLIE',
    'ALPHA',
  ];

  @override
  void initState() {
    super.initState();
    _initClient();
    _loadDraftData();
    _setupAutoSave();
  }

  Future<void> _initClient() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);
    
    if (token == null || token.isEmpty) {
      // User is not logged in - allow reporting without login
      setState(() {
        _isLoggedIn = false;
        _client = FrappeClient(baseUrl: AppConfig.frappeBaseUrl);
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
        // ignore JSON errors
      }
    }
    
    setState(() {
      _isLoggedIn = true;
      _client = client;
    });
  }

  @override
  void dispose() {
    _descriptionController.removeListener(_saveDraftData);
    _floorController.removeListener(_saveDraftData);
    _reporterNameController.removeListener(_saveDraftData);
    _reporterPhoneController.removeListener(_saveDraftData);
    _descriptionController.dispose();
    _floorController.dispose();
    _reporterNameController.dispose();
    _reporterPhoneController.dispose();
    _client.dispose();
    super.dispose();
  }

  // التحقق من رقم الجوال (10 أرقام بالضبط)
  bool _isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^\d{10}$');
    return phoneRegex.hasMatch(phone);
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;
    
      final loc = AppLocalizations.of(context);
    
    // Validate required fields: Location and Floor
    if (!_hasLocation || _selectedPosition == null) {
      setState(() {
        _bannerError = loc?.pleaseEnterLocation ?? 'Please select a location.';
      });
      return;
    }
    
    final floor = _floorController.text.trim();
    if (floor.isEmpty) {
      setState(() {
        _bannerError = loc?.pleaseEnterFloor ?? 'Please enter floor number.';
      });
      return;
    }
    
    // Validate reporter fields if not logged in
    if (!_isLoggedIn) {
      final reporterName = _reporterNameController.text.trim();
      final reporterPhone = _reporterPhoneController.text.trim();
      
      if (reporterName.isEmpty) {
        setState(() {
          _bannerError = loc?.pleaseEnterReporterName ?? 'Please enter reporter name.';
        });
        return;
      }
      if (reporterPhone.isEmpty) {
        setState(() {
          _bannerError = loc?.pleaseEnterReporterPhone ?? 'Please enter reporter phone number.';
        });
        return;
      }
      if (!_isValidPhone(reporterPhone)) {
        setState(() {
          _bannerError = loc?.invalidReporterPhoneNumber ?? 'Reporter phone number must be 10 digits.';
        });
        return;
      }
    }
    
    final description = _descriptionController.text.trim();
    
    setState(() {
      _isSubmitting = true;
      _bannerError = null;
    });
    
    try {
      await _client.saveReportCase(
        description: description.isEmpty ? '' : description,
        locationAddress: _locationAddress,
        latitude: _selectedPosition!.latitude,
        longitude: _selectedPosition!.longitude,
        floor: floor,
        caseType: _caseType,
        caseSeverity: _caseSeverity,
        reporterName: !_isLoggedIn ? _reporterNameController.text.trim() : null,
        reporterPhone: !_isLoggedIn ? _reporterPhoneController.text.trim() : null,
      );
      
      if (!mounted) return;
      
      // Clear draft data after successful save
      await _clearDraftData();
      
      // Show success dialog in center of screen
      _showSuccessDialog();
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
        _bannerError = loc?.failedToSaveReportCase ?? 'Failed to save report case. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showSuccessDialog() {
    final loc = AppLocalizations.of(context);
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
                  loc?.reportSentSuccessfully ?? 'Report sent successfully',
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
        
        // If user is not logged in, go back to login screen
        // Otherwise, just pop to previous screen
        if (!_isLoggedIn) {
          // Pop all screens until we reach login screen or go to login screen
          Navigator.of(context).popUntil((route) {
            // If we can pop, pop. Otherwise navigate to login
            return route.isFirst;
          });
          // If we're not at login screen, navigate to it
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        } else {
          // User is logged in, just pop to previous screen
          Navigator.of(context).pop(); // Close report case screen
        }
      }
    });
  }

  // Load draft data from SharedPreferences
  Future<void> _loadDraftData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load text fields
      final description = prefs.getString(_kDraftDescription);
      final floor = prefs.getString(_kDraftFloor);
      final reporterName = prefs.getString(_kDraftReporterName);
      final reporterPhone = prefs.getString(_kDraftReporterPhone);
      final caseType = prefs.getString(_kDraftCaseType);
      final caseSeverity = prefs.getString(_kDraftCaseSeverity);
      final locationAddress = prefs.getString(_kDraftLocationAddress);
      final latitude = prefs.getDouble(_kDraftLatitude);
      final longitude = prefs.getDouble(_kDraftLongitude);
      
      if (mounted) {
          setState(() {
          if (description != null) _descriptionController.text = description;
          if (floor != null) _floorController.text = floor;
          if (reporterName != null) _reporterNameController.text = reporterName;
          if (reporterPhone != null) _reporterPhoneController.text = reporterPhone;
          if (caseType != null) _caseType = caseType;
          if (caseSeverity != null) _caseSeverity = caseSeverity;
          if (locationAddress != null) {
            _locationAddress = locationAddress;
            _hasLocation = true;
          }
          if (latitude != null && longitude != null) {
            _selectedPosition = Position(
              latitude: latitude,
              longitude: longitude,
              timestamp: DateTime.now(),
              accuracy: 10.0,
              altitude: 0.0,
              heading: 0.0,
              speed: 0.0,
              speedAccuracy: 0.0,
              altitudeAccuracy: 0.0,
              headingAccuracy: 0.0,
            );
          }
          });
      }
    } catch (e) {
      debugPrint('Error loading draft data: $e');
  }
  }

  // Save draft data to SharedPreferences
  Future<void> _saveDraftData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setString(_kDraftDescription, _descriptionController.text);
      await prefs.setString(_kDraftFloor, _floorController.text);
      await prefs.setString(_kDraftReporterName, _reporterNameController.text);
      await prefs.setString(_kDraftReporterPhone, _reporterPhoneController.text);
      if (_caseType != null) {
        await prefs.setString(_kDraftCaseType, _caseType!);
      } else {
        await prefs.remove(_kDraftCaseType);
      }
      if (_caseSeverity != null) {
        await prefs.setString(_kDraftCaseSeverity, _caseSeverity!);
      } else {
        await prefs.remove(_kDraftCaseSeverity);
      }
      if (_locationAddress != null) {
        await prefs.setString(_kDraftLocationAddress, _locationAddress!);
      } else {
        await prefs.remove(_kDraftLocationAddress);
      }
      if (_selectedPosition != null) {
        await prefs.setDouble(_kDraftLatitude, _selectedPosition!.latitude);
        await prefs.setDouble(_kDraftLongitude, _selectedPosition!.longitude);
      } else {
        await prefs.remove(_kDraftLatitude);
        await prefs.remove(_kDraftLongitude);
      }
    } catch (e) {
      debugPrint('Error saving draft data: $e');
    }
  }

  // Clear draft data after successful save
  Future<void> _clearDraftData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kDraftDescription);
      await prefs.remove(_kDraftFloor);
      await prefs.remove(_kDraftReporterName);
      await prefs.remove(_kDraftReporterPhone);
      await prefs.remove(_kDraftCaseType);
      await prefs.remove(_kDraftCaseSeverity);
      await prefs.remove(_kDraftLocationAddress);
      await prefs.remove(_kDraftLatitude);
      await prefs.remove(_kDraftLongitude);
    } catch (e) {
      debugPrint('Error clearing draft data: $e');
    }
  }

  // Setup auto-save listeners
  void _setupAutoSave() {
    _descriptionController.addListener(_saveDraftData);
    _floorController.addListener(_saveDraftData);
    _reporterNameController.addListener(_saveDraftData);
    _reporterPhoneController.addListener(_saveDraftData);
      }

  Future<void> _showLocationBottomSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _LocationBottomSheet(
        onLocationSelected: (position, address) {
      setState(() {
        _hasLocation = true;
        _selectedPosition = position;
            _locationAddress = address;
      });
          _saveDraftData(); // Save location when selected
        },
      ),
      );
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
            // Title
            Padding(
              padding: const EdgeInsets.only(top: 78, left: 24, right: 24),
              child: Center(
                child: Text(
                  loc?.reportCase ?? 'Report Case',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w500,
                    height: 1.5, // 150% line height
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 32), // Space between title and location button
            // Main Content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Location Card - Figma specifications
                    GestureDetector(
                      onTap: () {
                        _showLocationBottomSheet();
                      },
                      child: Container(
                        width: double.infinity,
                        height: 169,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: const Color(0xFF8EC9E4),
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 34.4, sigmaY: 34.4),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white,
                                    Colors.white.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                              child: Stack(
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        color: Colors.black87,
                                        size: 24,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        loc?.addLocation ?? 'Add Location',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _locationAddress ?? (loc?.supportOthersWithCaseLocation ?? 'Support others with the case location'),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_hasLocation)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF8EC9E4),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Floor field
                    Text(
                      loc?.floor ?? 'Floor',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _floorController,
                        decoration: InputDecoration(
                          hintText: loc?.enterFloor ?? 'Enter floor number',
                          hintStyle: TextStyle(color: Colors.grey[500]),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Case Type Label
                    Text(
                      loc?.caseType ?? 'Case Type',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Case Type Dropdown
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButton<String>(
                        value: _caseType,
                        hint: Text(
                          loc?.selectCaseType ?? 'Select Case Type',
                          style: TextStyle(color: Colors.grey[500]),
                        ),
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: _caseTypes.map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _caseType = newValue;
                          });
                          _saveDraftData(); // Save when case type changes
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Case Severity Label
                    Text(
                      loc?.caseSeverity ?? 'Case Severity',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Case Severity Dropdown
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButton<String>(
                        value: _caseSeverity,
                        hint: Text(
                          loc?.selectCaseSeverity ?? 'Select Case Severity',
                          style: TextStyle(color: Colors.grey[500]),
                        ),
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: _caseSeverities.map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _caseSeverity = newValue;
                          });
                          _saveDraftData(); // Save when case severity changes
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Reporter fields (only if not logged in)
                    if (!_isLoggedIn) ...[
                      Text(
                        loc?.reporterName ?? 'Reporter Name',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        child: TextField(
                          controller: _reporterNameController,
                          decoration: InputDecoration(
                            hintText: loc?.pleaseEnterReporterName ?? 'Please enter reporter name',
                            hintStyle: TextStyle(color: Colors.grey[500]),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        loc?.reporterPhoneNumber ?? 'Reporter Phone Number',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        child: TextField(
                          controller: _reporterPhoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: InputDecoration(
                            hintText: loc?.pleaseEnterReporterPhone ?? 'Please enter reporter phone number',
                            hintStyle: TextStyle(color: Colors.grey[500]),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    // Description Label
                    Text(
                      loc?.description ?? 'Description',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Description Text Field
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _descriptionController,
                        maxLines: 6,
                        decoration: InputDecoration(
                          hintText: loc?.describeTheSituation ?? 'Describe the situation',
                          hintStyle: TextStyle(color: Colors.grey[500]),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    if (_bannerError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red[200]!),
                          ),
                          child: Text(
                            _bannerError!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              // Clear draft data and local controllers on cancel
                              await _clearDraftData();
                              _descriptionController.clear();
                              _floorController.clear();
                              _reporterNameController.clear();
                              _reporterPhoneController.clear();
                              setState(() {
                                _caseType = null;
                                _caseSeverity = null;
                                _hasLocation = false;
                                _selectedPosition = null;
                                _locationAddress = null;
                              });
                              if (mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: Colors.grey[400]!),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              loc?.cancel ?? 'Cancel',
                              style: const TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isSubmitting ? null : _submitReport,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF8EC9E4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8EC9E4)),
                                    ),
                                  )
                                : Text(
                                    loc?.report ?? 'Report',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: MediaQuery.of(context).viewInsets.bottom > 0 ? 50 : 24), // Extra space when keyboard is visible
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
      resizeToAvoidBottomInset: true,
    );
  }
}

class _LocationBottomSheet extends StatefulWidget {
  final Function(Position, String) onLocationSelected;

  const _LocationBottomSheet({required this.onLocationSelected});

  @override
  State<_LocationBottomSheet> createState() => _LocationBottomSheetState();
}

class _LocationBottomSheetState extends State<_LocationBottomSheet> {
  Position? _selectedPosition;
  String? _selectedAddress;
  GoogleMapController? _mapController;
  LatLng? _selectedLatLng;
  Set<Marker> _markers = {};
  LatLng _initialCameraPosition = const LatLng(24.7136, 46.6753); // Riyadh default

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        final loc = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc?.locationServicesDisabled ?? 'Location services are disabled.')),
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          final loc = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(loc?.locationPermissionsDenied ?? 'Location permissions are denied.')),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        final loc = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc?.locationPermissionsPermanentlyDenied ?? 'Location permissions are permanently denied.')),
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _selectedPosition = position;
        _selectedAddress = '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
      });

      widget.onLocationSelected(position, _selectedAddress!);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${loc?.errorGettingLocation ?? 'Error getting location'}: $e')),
      );
    }
  }

  void _onMapTap(LatLng location) {
    setState(() {
      _selectedLatLng = location;
      _markers = {
        Marker(
          markerId: const MarkerId('selected_location'),
          position: location,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ),
      };
      _selectedAddress = '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
    });
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  Future<void> _selectLocationOnMap() async {
    // Get current location first to center the map
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
          Position position = await Geolocator.getCurrentPosition();
          setState(() {
            _initialCameraPosition = LatLng(position.latitude, position.longitude);
          });
          if (_mapController != null) {
            _mapController!.animateCamera(
              CameraUpdate.newLatLng(_initialCameraPosition),
            );
          }
        }
      }
    } catch (e) {
      // Use default location if GPS fails
    }
  }

  void _confirmMapSelection() {
    if (_selectedLatLng != null) {
      final position = Position(
        latitude: _selectedLatLng!.latitude,
        longitude: _selectedLatLng!.longitude,
        timestamp: DateTime.now(),
        accuracy: 10.0,
        altitude: 0.0,
        heading: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        altitudeAccuracy: 0.0,
        headingAccuracy: 0.0,
      );
      
      widget.onLocationSelected(position, _selectedAddress!);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    // Initialize map with current location if available
    _selectLocationOnMap();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(Icons.location_on, size: 24),
                const SizedBox(width: 12),
                Text(
                  loc?.location ?? 'Location',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          // Current Location Option
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: _getCurrentLocation,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.my_location, color: Colors.black54),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc?.currentLocation ?? 'Current Location',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            loc?.useYourCurrentGpsLocation ?? 'Use your current GPS location',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Pin on Map Option
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.map, color: Colors.black54),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        loc?.pinOnMap ?? 'Pin on Map',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Google Map
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: _initialCameraPosition,
                            zoom: 14.0,
                          ),
                          onMapCreated: _onMapCreated,
                          onTap: _onMapTap,
                          markers: _markers,
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: false,
                          mapType: MapType.normal,
                        ),
                        // Zoom controls and my location button
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Column(
                            children: [
                              // Zoom in button
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.add, size: 20),
                                  onPressed: () {
                                    _mapController?.animateCamera(
                                      CameraUpdate.zoomIn(),
                                    );
                                  },
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                              const SizedBox(height: 4),
                              // Zoom out button
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.remove, size: 20),
                                  onPressed: () {
                                    _mapController?.animateCamera(
                                      CameraUpdate.zoomOut(),
                                    );
                                  },
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // My location button
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.my_location, size: 20),
                              onPressed: () async {
                                try {
                                  bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
                                  if (serviceEnabled) {
                                    LocationPermission permission = await Geolocator.checkPermission();
                                    if (permission == LocationPermission.denied) {
                                      permission = await Geolocator.requestPermission();
                                    }
                                    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
                                      Position position = await Geolocator.getCurrentPosition();
                                      final latLng = LatLng(position.latitude, position.longitude);
                                      if (_mapController != null) {
                                        _mapController!.animateCamera(
                                          CameraUpdate.newLatLngZoom(latLng, 15.0),
                                        );
                                        // Add marker at current location
                                        setState(() {
                                          _selectedLatLng = latLng;
                                          _markers = {
                                            Marker(
                                              markerId: const MarkerId('selected_location'),
                                              position: latLng,
                                              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
                                            ),
                                          };
                                          _selectedAddress = '${latLng.latitude.toStringAsFixed(6)}, ${latLng.longitude.toStringAsFixed(6)}';
                                        });
                                      }
                                    }
                                  }
                                } catch (e) {
                                  // Handle error silently
                                }
                              },
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  loc?.tapOnMapToSelectLocation ?? 'Tap on the map to select a location',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Add Location Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_selectedPosition != null || _selectedLatLng != null)
                    ? () {
                        if (_selectedPosition != null) {
                          widget.onLocationSelected(_selectedPosition!, _selectedAddress!);
                        } else if (_selectedLatLng != null) {
                          _confirmMapSelection();
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF9FD18C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  loc?.addLocation ?? 'Add Location',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

