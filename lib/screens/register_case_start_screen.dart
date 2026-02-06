/**
 * @Screen Purpose:
 *   Initial screen for case registration workflow. Sets up API key, language preferences
 *   (paramedic and patient languages), and prepares the case registration session before
 *   starting audio recording. Validates API key and ensures draft main chat record exists.
 * 
 * @Called by:
 *   - RegisterCaseListScreen: When paramedic accepts a case
 * 
 * @Calls:
 *   - RegisterCaseRecordingScreen: When user starts recording after API key validation
 *   - RegisterCaseFieldsScreen: When navigating back from fields screen
 * 
 * @Important Functionalities:
 *   - API key loading and validation from server
 *   - Paramedic language selection (Arabic/English)
 *   - Patient language selection from available translation languages
 *   - Draft main chat record creation/retrieval
 *   - Case information display (from accepted report case)
 *   - API key error handling
 *   - Language preference loading
 *   - Navigation to recording screen with all required parameters
 *   - Back navigation handling with confirmation dialog
 */
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../l10n/app_localizations.dart';
import '../services/frappe_client.dart';
import '../config/app_config.dart';
import 'register_case_recording_screen.dart';
import 'register_case_fields_screen.dart';
import '../models/main_chat_payload.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';
String _draftMainChatKeyForReportCase(String reportCaseName) => 'draft_main_chat_name_$reportCaseName';

class RegisterCaseStartScreen extends StatefulWidget {
  final String? description;
  final String? reportCase;
  final String? mainChatName;
  
  const RegisterCaseStartScreen({
    super.key,
    this.description,
    this.reportCase,
    this.mainChatName,
  });

  @override
  State<RegisterCaseStartScreen> createState() => _RegisterCaseStartScreenState();
}

class _RegisterCaseStartScreenState extends State<RegisterCaseStartScreen> {
  FrappeClient? _client;
  String? _apiKey;
  String? _promptTranslation;
  bool _isLoadingApiKey = false;
  bool _isValidatingApiKey = false;
  bool _apiKeyValid = false;
  String? _apiKeyError;
  bool _isHandlingBack = false;
  String? _mainChatName;
  
  // Language selection
  String? _selectedParamedicLang; // 'ar' or 'en'
  String? _selectedPatientLang; // code from Translation Languages
  List<Map<String, dynamic>> _availableLanguages = [];
  bool _isLoadingLanguages = false;

  @override
  void initState() {
    super.initState();
    _mainChatName = widget.mainChatName;
    // تعيين لغة المسعف إلى عربي افتراضياً
    _selectedParamedicLang = 'ar';
    _initClientAndLoadApiKey();
  }

  Future<void> _initClientAndLoadApiKey() async {
    // تهيئة FrappeClient أولاً
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);
    
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoadingApiKey = false;
          _apiKeyError = 'Authentication token not found. Please login again.';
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
    
    if (mounted) {
      setState(() {
        _client = client;
      });
    }

    // Ensure a draft main chat record exists for accepted report cases (do not block UI)
    _ensureDraftMainChat();
    
    // جلب API key مباشرة بعد تهيئة Client
    await _loadApiKey();
  }

  Future<void> _loadApiKey() async {
    if (_client == null) {
      if (mounted) {
        setState(() {
          _isLoadingApiKey = false;
          _apiKeyError = 'Client not initialized. Please try again.';
        });
      }
      return;
    }

    setState(() {
      _isLoadingApiKey = true;
      _apiKeyError = null;
    });

    try {
      debugPrint('📡 Loading API key from server...');
      final settings = await _client!.getSettings();
      debugPrint('📦 Settings received: ${settings.keys}');
      
      // محاولة استخراج API key بأشكال مختلفة
      String? apiKey;
      
      // الشكل الأول: api_key مباشرة (الأكثر شيوعاً)
      apiKey = settings['api_key'] as String?;
      
      // الشكل الثاني: openai_api_key مباشرة
      if (apiKey == null || apiKey.isEmpty) {
        apiKey = settings['openai_api_key'] as String?;
      }
      
      // الشكل الثالث: openai_api_key في nested object
      if ((apiKey == null || apiKey.isEmpty) && settings['openai'] is Map) {
        apiKey = (settings['openai'] as Map)['api_key'] as String?;
      }
      
      // تنظيف API key من المسافات الزائدة
      if (apiKey != null) {
        apiKey = apiKey.trim();
      }
      
      // استخراج prompt_translation من settings
      String? promptTranslation;
      if (settings['prompt_translation'] is String) {
        promptTranslation = settings['prompt_translation'] as String;
        if (promptTranslation.isNotEmpty) {
          debugPrint('✅ Translation prompt loaded from settings');
        }
      }
      
      if (apiKey != null && apiKey.isNotEmpty) {
        debugPrint('✅ API key loaded successfully (length: ${apiKey.length})');
        _apiKey = apiKey;
        _promptTranslation = promptTranslation; // حفظ prompt الترجمة
        await _validateApiKey(apiKey);
      } else {
        debugPrint('⚠️ API key not found in settings response');
        if (mounted) {
          setState(() {
            _isLoadingApiKey = false;
            _apiKeyError = 'API key not found in server response';
          });
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error loading API key: $e');
      if (mounted) {
        setState(() {
          _isLoadingApiKey = false;
          _apiKeyError = e.toString();
        });
      }
    }
    
    // Load translation languages
    _loadTranslationLanguages();
  }
  
  Future<void> _loadTranslationLanguages() async {
    if (_client == null) return;
    
    setState(() {
      _isLoadingLanguages = true;
    });
    
    try {
      final languages = await _client!.getTranslationLanguages();
      if (mounted) {
        setState(() {
          _availableLanguages = languages.isNotEmpty 
              ? languages 
              : _getDefaultLanguages(); // Fallback to default languages if empty
          _isLoadingLanguages = false;
          // Set default patient language if not already selected
          if (_selectedPatientLang == null && _availableLanguages.isNotEmpty) {
            final defaultLang = _availableLanguages.firstWhere(
              (lang) => lang['code'] == 'en',
              orElse: () => _availableLanguages.first,
            );
            _selectedPatientLang = defaultLang['code'] as String?;
          }
        });
      }
    } catch (e) {
      debugPrint('⚠️ Error loading translation languages: $e');
      // Use default languages as fallback
      if (mounted) {
        setState(() {
          _availableLanguages = _getDefaultLanguages();
          _isLoadingLanguages = false;
          // Set default patient language
          if (_selectedPatientLang == null) {
            _selectedPatientLang = 'en';
          }
        });
      }
    }
  }

  // Default languages fallback (Arabic and English)
  List<Map<String, dynamic>> _getDefaultLanguages() {
    return [
      {
        'code': 'ar',
        'arabic_name': 'العربية',
        'english_name': 'Arabic',
      },
      {
        'code': 'en',
        'arabic_name': 'الإنجليزية',
        'english_name': 'English',
      },
    ];
  }

  Future<void> _validateApiKey(String apiKey) async {
    setState(() {
      _isValidatingApiKey = true;
      _apiKeyValid = false;
      _apiKeyError = null;
    });

    try {
      final resp = await http.get(
        Uri.parse('https://api.openai.com/v1/models'),
        headers: {
          'Authorization': 'Bearer $apiKey',
        },
      ).timeout(const Duration(seconds: 8));

      if (resp.statusCode == 200) {
        debugPrint('✅ OpenAI API key validated');
        if (mounted) {
          setState(() {
            _apiKeyValid = true;
            _isLoadingApiKey = false;
            _isValidatingApiKey = false;
          });
        }
      } else {
        debugPrint('❌ OpenAI key invalid: ${resp.statusCode} ${resp.reasonPhrase}');
        if (mounted) {
          setState(() {
            _apiKeyValid = false;
            _isLoadingApiKey = false;
            _isValidatingApiKey = false;
            _apiKeyError = 'التسجيل خارج الخدمة حالياً (مفتاح غير صالح)';
          });
        }
      }
    } catch (e) {
      debugPrint('❌ OpenAI key validation error: $e');
      if (mounted) {
        setState(() {
          _apiKeyValid = false;
          _isLoadingApiKey = false;
          _isValidatingApiKey = false;
          _apiKeyError = 'التسجيل خارج الخدمة حالياً (تعذر التحقق من المفتاح)';
        });
      }
    }
  }

  Future<void> _updateStatusToInProgress() async {
    if (widget.reportCase == null || widget.reportCase!.isEmpty || _client == null) {
      return;
    }
    
    try {
      await _client!.updateReportCaseStatus(
        reportCaseName: widget.reportCase!,
        status: 'تحت المعالجة',
      );
    } catch (e) {
      debugPrint('Error updating report case status to In Progress: $e');
      // Continue even if update fails
    }
  }

  Future<void> _revertStatusToReported() async {
    if (widget.reportCase == null || widget.reportCase!.isEmpty || _client == null) {
      return;
    }

    try {
      await _client!.updateReportCaseStatus(
        reportCaseName: widget.reportCase!,
        status: 'تم رفع البلاغ',
      );
    } catch (e) {
      debugPrint('Error reverting report case status to Reported: $e');
      // Continue even if update fails
    }
  }

  Future<String?> _ensureDraftMainChat() async {
    final client = _client;
    final reportCaseName = widget.reportCase;
    if (client == null) return null;
    if (reportCaseName == null || reportCaseName.isEmpty) return null;

    // If we already have a main chat name (coming from History resume), persist mapping then return.
    if (_mainChatName != null && _mainChatName!.isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final key = _draftMainChatKeyForReportCase(reportCaseName);
        final existing = prefs.getString(key);
        if (existing == null || existing.isEmpty) {
          await prefs.setString(key, _mainChatName!);
        }
      } catch (_) {
        // ignore
      }
      return _mainChatName;
    }

    // Try cached mapping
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

    // Create empty draft linked to report_case
    try {
      final currentUser = client.currentUser;
      final nameValue = currentUser?['name'];
      final registerBy = nameValue is String ? nameValue : null;

      final payload = <String, dynamic>{
        'report_case': reportCaseName,
        'status': 'Draft',
      };
      if (widget.description != null && widget.description!.trim().isNotEmpty) {
        payload['chief_complaint'] = widget.description!.trim();
      }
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
      debugPrint('Failed to create draft main chat on start screen: $e');
    }
    return null;
  }

  Future<void> _deleteDraftMainChatIfAny() async {
    final client = _client;
    final reportCaseName = widget.reportCase;
    if (client == null) return;
    if (reportCaseName == null || reportCaseName.isEmpty) return;

    String? name = _mainChatName;
    if (name == null || name.isEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        name = prefs.getString(_draftMainChatKeyForReportCase(reportCaseName));
      } catch (_) {
        // ignore
      }
    }

    if (name == null || name.isEmpty) return;

    try {
      await client.deleteMainChatByName(mainChatName: name);
    } catch (e) {
      // Fallback: if delete is not permitted on backend, at least mark it cancelled.
      debugPrint('Failed to delete main chat draft ($name): $e');
      try {
        await client.saveMobileMainChat({
          'name': name,
          'status': 'Cancelled',
        });
      } catch (e2) {
        debugPrint('Failed to mark main chat draft as Cancelled ($name): $e2');
      }
    }
  }

  Future<void> _handleBackPressed() async {
    if (_isHandlingBack) return;
    _isHandlingBack = true;

    try {
      // If this screen isn't tied to a reported case, just go back.
      if (widget.reportCase == null || widget.reportCase!.isEmpty) {
        if (mounted) Navigator.of(context).pop();
        return;
      }

      final shouldLeave = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) {
              final l = AppLocalizations.of(ctx);
              return AlertDialog(
                title: Text(
                  l?.confirmCancelAcceptCase ?? 'Confirm cancel accepting the case',
                ),
                content: Text(
                  l?.cancelAcceptCaseMessage ?? 'Do you want to cancel accepting the case?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(l?.cancel ?? 'Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(l?.confirm ?? 'Confirm'),
                  ),
                ],
              );
            },
          ) ??
          false;

      if (!shouldLeave) return;

      // Delete the created draft main chat record when canceling acceptance
      await _deleteDraftMainChatIfAny();

      await _revertStatusToReported();

      // Clear local draft mapping if user cancels acceptance
      final reportCaseName = widget.reportCase;
      if (reportCaseName != null && reportCaseName.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_draftMainChatKeyForReportCase(reportCaseName));
        } catch (_) {
          // ignore
        }
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      _isHandlingBack = false;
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (!didPop) {
          await _handleBackPressed();
        }
      },
      child: Scaffold(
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
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                      ),
                      children: [
                        TextSpan(
                          text: '${loc?.record ?? 'Record.'} ',
                          style: const TextStyle(color: Colors.black87),
                        ),
                        TextSpan(
                          text: '${loc?.save ?? 'Save'} ',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        TextSpan(
                          text: loc?.revisitAnytime ?? 'Revisit anytime',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Description
              if (widget.description != null && widget.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32, left: 24, right: 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Text(
                      widget.description!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              // Recording Card
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 34.4, sigmaY: 34.4),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Language Selection Fields (Side by Side)
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                              // Paramedic Language
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppLocalizations.of(context)?.paramedicLanguage ?? 'Paramedic Language',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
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
                                        value: _selectedParamedicLang,
                                        isExpanded: true,
                                        underline: const SizedBox(),
                                        items: [
                                          DropdownMenuItem<String>(
                                            value: 'ar',
                                            child: Text(AppLocalizations.of(context)?.arabic ?? 'العربية'),
                                          ),
                                          DropdownMenuItem<String>(
                                            value: 'en',
                                            child: Text(AppLocalizations.of(context)?.english ?? 'English'),
                                          ),
                                        ],
                                        onChanged: (String? newValue) {
                                          setState(() {
                                            _selectedParamedicLang = newValue;
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Patient Language
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppLocalizations.of(context)?.patientLanguage ?? 'Patient Language',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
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
                                      child: _isLoadingLanguages
                                          ? const Padding(
                                              padding: EdgeInsets.symmetric(vertical: 16),
                                              child: Center(
                                                child: SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(strokeWidth: 2),
                                                ),
                                              ),
                                            )
                                          : DropdownButton<String>(
                                              value: _selectedPatientLang,
                                              isExpanded: true,
                                              underline: const SizedBox(),
                                              hint: Text(
                                                AppLocalizations.of(context)?.selectPatientLanguage ?? 'Select Patient Language',
                                                style: TextStyle(color: Colors.grey[500]),
                                              ),
                                              items: [
                                                // خيار "كشف تلقائي" في أول القائمة
                                                DropdownMenuItem<String>(
                                                  value: 'auto',
                                                  child: Text(
                                                    AppLocalizations.of(context)?.autoDetect ?? 'Auto Detect',
                                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                                  ),
                                                ),
                                                // باقي اللغات
                                                ..._availableLanguages.map((lang) {
                                                  final code = lang['code'] as String? ?? '';
                                                  final arabicName = lang['arabic_name'] as String? ?? '';
                                                  final englishName = lang['english_name'] as String? ?? '';
                                                  // عرض الاسم حسب لغة التطبيق
                                                  final isArabic = AppLocalizations.of(context)?.localeName == 'ar';
                                                  final displayName = isArabic
                                                      ? (arabicName.isNotEmpty ? arabicName : (englishName.isNotEmpty ? englishName : code))
                                                      : (englishName.isNotEmpty ? englishName : (arabicName.isNotEmpty ? arabicName : code));
                                                  return DropdownMenuItem<String>(
                                                    value: code,
                                                    child: Text(displayName),
                                                  );
                                                }).toList(),
                                              ],
                                              onChanged: (String? newValue) {
                                                setState(() {
                                                  _selectedPatientLang = newValue;
                                                });
                                              },
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                // Microphone Button
                                GestureDetector(
                                  onTap: () async {
                                    // التحقق من وجود API key قبل الانتقال
                                    if (_isLoadingApiKey) {
                                      return;
                                    }
                                    
                                    if (_apiKey == null || _apiKey!.isEmpty || !_apiKeyValid) {
                                      await _ensureDraftMainChat();
                                      // السماح بالمتابعة بدون تسجيل صوتي
                                      if (mounted) {
                                        Navigator.of(context).pushReplacement(
                                          MaterialPageRoute(
                                            builder: (_) => RegisterCaseFieldsScreen(
                                              transcripts: const [],
                                              formDraft: MainChatPayload.fromPartial({
                                                'report_case': widget.reportCase ?? '',
                                                'chief_complaint': widget.description ?? '',
                                                'description': widget.description ?? '',
                                              }),
                                              mainChatName: _mainChatName,
                                            ),
                                          ),
                                        );
                                      }
                                      return;
                                    }
                                    
                                    await _ensureDraftMainChat();
                                    // Update status to "تحت المعالجة" when recording starts
                                    await _updateStatusToInProgress();
                                    
                                    // Validate language selection (allow "auto" for patient language)
                                    if (_selectedParamedicLang == null || _selectedPatientLang == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            AppLocalizations.of(context)?.pleaseSelectLanguages ?? 'Please select both languages',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    
                                    if (mounted) {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => RegisterCaseRecordingScreen(
                                            reportCase: widget.reportCase,
                                            apiKey: _apiKey,
                                            promptTranslation: _promptTranslation,
                                            paramedicLang: _selectedParamedicLang!,
                                            patientLang: _selectedPatientLang!,
                                            mainChatName: _mainChatName,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF8EC9E4),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF8EC9E4).withOpacity(0.3),
                                          blurRadius: 20,
                                          spreadRadius: 5,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.mic,
                                      color: Colors.white,
                                      size: 60,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                // Loading/Error indicator
                                if (_isLoadingApiKey || _isValidatingApiKey)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          loc?.establishingConnection ?? 'Establishing connection...',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else if (_apiKeyError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: Column(
                                      children: [
                                        Text(
                                          'التسجيل خارج الخدمة حالياً',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.red[600],
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF8EC9E4),
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                          ),
                                          onPressed: () {
                                            _ensureDraftMainChat();
                                            Navigator.of(context).pushReplacement(
                                              MaterialPageRoute(
                                                builder: (_) => RegisterCaseFieldsScreen(
                                                  transcripts: const [],
                                                  formDraft: MainChatPayload.fromPartial({
                                                    'report_case': widget.reportCase ?? '',
                                                    'chief_complaint': widget.description ?? '',
                                                    'description': widget.description ?? '',
                                                  }),
                                                  mainChatName: _mainChatName,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Text(
                                            loc?.continueToFields ?? 'Continue to fields',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                // Instruction Text
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    loc?.tapTheRecordButton ?? 'Tap the record button to let the AI listen and help you understand the patient\'s condition in real time',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black87,
                                      height: 1.5,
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
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

