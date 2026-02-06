/**
 * @Screen Purpose:
 *   Detailed view screen for reported cases (Report Case records). Displays case information
 *   including type, severity, location, description, reporter details, and date/time.
 *   Provides read-only view of emergency case reports.
 * 
 * @Called by:
 *   - HistoryScreen: When user taps on a reported case
 * 
 * @Calls:
 *   - (No navigation to other screens - read-only view)
 * 
 * @Important Functionalities:
 *   - Case data loading from server by report case name
 *   - Case information display (type, severity, location, description)
 *   - Reporter information display (name, phone)
 *   - Date and time display
 *   - Phone number dialing functionality
 *   - Error handling and loading states
 *   - Authentication validation
 *   - Read-only view of case details
 */
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../config/app_config.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class ViewReportedCaseScreen extends StatefulWidget {
  final String reportCaseName;

  const ViewReportedCaseScreen({super.key, required this.reportCaseName});

  @override
  State<ViewReportedCaseScreen> createState() => _ViewReportedCaseScreenState();
}

class _ViewReportedCaseScreenState extends State<ViewReportedCaseScreen> {
  FrappeClient? _client;
  Map<String, dynamic>? _caseData;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initClientAndLoad();
  }

  Future<void> _initClientAndLoad() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);

    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'يجب تسجيل الدخول للاطلاع على تفاصيل الحالة.';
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
      } catch (_) {}
    }

    setState(() {
      _client = client;
    });

    await _loadCase();
  }

  Future<void> _loadCase() async {
    final client = _client;
    if (client == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await client.getReportCaseByName(widget.reportCaseName);
      if (!mounted) return;
      setState(() {
        _caseData = data;
        _loading = false;
      });
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final data = _caseData;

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
                      height: 1.5,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: _buildBody(loc, data),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppLocalizations? loc, Map<String, dynamic>? data) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _error!,
              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8EC9E4),
              ),
              onPressed: _loadCase,
              child: Text(loc?.retry ?? 'Retry'),
            ),
          ],
        ),
      );
    }
    if (data == null) {
      return Center(
        child: Text(loc?.noCasesFound ?? 'No cases found'),
      );
    }

    final description = data['description'] as String? ?? '';
    final caseType = data['case_type'] as String? ?? '';
    final caseSeverity = data['case_severity'] as String? ?? '';
    final reporterName = data['reporter_name'] as String? ?? '';
    final reporterPhone = data['reporter_phone'] as String? ?? '';
    final floor = data['floor'] as String? ?? '';
    final creation = data['creation'] as String? ?? '';
    final latitude = (data['latitude'] as num?)?.toDouble();
    final longitude = (data['longitude'] as num?)?.toDouble();

    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Location Card (read-only) — same visual style
          Container(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.black87),
                    const SizedBox(width: 8),
                    Text(
                      loc?.location ?? 'Location',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const Spacer(),
                    if (latitude != null && longitude != null)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: TextButton.icon(
                          onPressed: () => _openMaps(latitude, longitude),
                          icon: const Icon(Icons.map, color: Color(0xFF8EC9E4)),
                          label: const Text(
                            'Open in Maps',
                            style: TextStyle(color: Color(0xFF8EC9E4)),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  latitude != null && longitude != null
                      ? '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}'
                      : (loc?.locationNotAvailable ?? 'Location not available'),
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Floor
          Text(
            loc?.floor ?? 'Floor',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          _readOnlyField(floor.isNotEmpty ? floor : '-'),
          const SizedBox(height: 24),
          // Case Type
          Text(
            loc?.caseType ?? 'Case Type',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          _readOnlyField(caseType.isNotEmpty ? caseType : '-'),
          const SizedBox(height: 24),
          // Case Severity
          Text(
            loc?.caseSeverity ?? 'Case Severity',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          _readOnlyField(caseSeverity.isNotEmpty ? caseSeverity : '-'),
          const SizedBox(height: 24),
          // Reporter Name (if available)
          if (reporterName.isNotEmpty) ...[
            Text(
              loc?.reporterName ?? 'Reporter Name',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _readOnlyField(reporterName),
            const SizedBox(height: 24),
          ],
          // Reporter Phone
          Text(
            loc?.reporterPhoneNumber ?? 'Reporter Phone Number',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          _readOnlyField(reporterPhone.isNotEmpty ? reporterPhone : '-'),
          const SizedBox(height: 24),
          // Description
          Text(
            loc?.description ?? 'Description',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          _readOnlyField(
            description.isNotEmpty ? description : '-',
            multiline: true,
          ),
          if (creation.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Date',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            _readOnlyField(creation),
          ],
        ],
      ),
    );
  }

  void _openMaps(double lat, double lon) async {
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lon');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Widget _readOnlyField(String value, {bool multiline = false}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey[300]!,
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 14,
          color: Colors.black87,
          height: 1.4,
        ),
        maxLines: multiline ? null : 2,
        overflow: multiline ? TextOverflow.visible : TextOverflow.ellipsis,
      ),
    );
  }
}

