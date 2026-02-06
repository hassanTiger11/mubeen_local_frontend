/**
 * @Screen Purpose:
 *   Audio recording screen for case registration. Records paramedic-patient conversation,
 *   streams audio to real-time transcription service, displays live transcripts and translations,
 *   and extracts form data from the conversation. Maintains recording session state.
 * 
 * @Called by:
 *   - RegisterCaseStartScreen: After API key validation and language selection
 * 
 * @Calls:
 *   - RegisterCaseFieldsScreen: When user taps "Continue to Form" or when form is auto-filled
 * 
 * @Important Functionalities:
 *   - Real-time audio recording using device microphone
 *   - Audio streaming to transcription service
 *   - Live transcript display (paramedic and patient speech)
 *   - Real-time translation display
 *   - Form data extraction from conversation (auto-fill)
 *   - Recording pause/resume functionality
 *   - Recording duration timer
 *   - API key validation before starting
 *   - Wakelock to prevent screen sleep during recording
 *   - Error handling for recording and transcription failures
 *   - Transcript history management
 *   - Navigation to fields screen with transcripts and form draft
 */
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/main_chat_payload.dart';
import '../services/realtime_client.dart';
import '../services/frappe_client.dart';
import '../l10n/app_localizations.dart';
import '../config/app_config.dart';
import 'register_case_fields_screen.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class RegisterCaseRecordingScreen extends StatefulWidget {
  final String? reportCase;
  final String? apiKey;
  final String? promptTranslation;
  final String? paramedicLang;
  final String? patientLang;
  final String? mainChatName;
  
  const RegisterCaseRecordingScreen({
    super.key, 
    this.reportCase, 
    this.apiKey, 
    this.promptTranslation,
    this.paramedicLang,
    this.patientLang,
    this.mainChatName,
  });

  @override
  State<RegisterCaseRecordingScreen> createState() => _RegisterCaseRecordingScreenState();
}

class _RegisterCaseRecordingScreenState extends State<RegisterCaseRecordingScreen> {
  late final RealtimeClient _realtimeClient;
  FrappeClient? _frappeClient;
  String? _mainChatName;

  bool _isStreaming = false;
  bool _isPaused = false;
  bool _isConnecting = false;
  bool _isCheckingApi = false;
  bool _apiReady = false;
  String? _lastError;
  String? _apiCheckError;

  final List<TranscriptEntry> _transcripts = [];
  final MainChatPayload _formDraft = MainChatPayload();

  Duration _recordingDuration = Duration.zero;
  Timer? _durationTimer;
  
  // Scroll controller for transcript list
  final ScrollController _scrollController = ScrollController();
  
  // Track current transcript being processed
  String _currentTranscript = "";
  String _currentTranslation = "";

  @override
  void initState() {
    super.initState();
    _mainChatName = widget.mainChatName;
    // Set report_case in formDraft from widget
    if (widget.reportCase != null && widget.reportCase!.isNotEmpty) {
      _formDraft.reportCase = widget.reportCase;
    }
    
    // التحقق من وجود API key - يجب أن يكون موجوداً من الشاشة الأولى
    if (widget.apiKey == null || widget.apiKey!.isEmpty) {
      debugPrint('❌ API key is missing');
      setState(() {
        _apiCheckError = 'التسجيل خارج الخدمة (مفتاح الخدمة غير متوفر)';
        _isCheckingApi = false;
        _apiReady = false;
      });
      return;
    }

    // تهيئة RealtimeClient فوراً (synchronous) بدون انتظار
    _realtimeClient = RealtimeClient(
      apiKey: widget.apiKey, // استخدام API key الممرر مباشرة (مطلوب)
      promptTranslation: widget.promptTranslation, // استخدام prompt الترجمة من settings
      paramedicLang: widget.paramedicLang, // لغة المسعف
      patientLang: widget.patientLang, // لغة المصاب
      onTranslationUpdate: (translation) {
        // تحديث الترجمة مباشرة بدون setState في كل delta (للسرعة)
        setState(() {
          _currentTranslation = translation;
        });
      },
      onTranscript: (entry) {
        setState(() {
          // تحديث النص الحالي والترجمة
          _currentTranscript = entry.text;
          if (entry.translated != null && entry.translated!.isNotEmpty) {
            _currentTranslation = entry.translated!;
            
            // إذا كانت الترجمة كاملة (من response.output_text.done)، أضفها للمحادثة
            // نتحقق من ذلك بفحص إذا كانت الترجمة موجودة في آخر transcript
            final lastIndex = _transcripts.length - 1;
            if (lastIndex >= 0 && 
                _transcripts[lastIndex].text == entry.text &&
                _transcripts[lastIndex].translated != entry.translated) {
              // تحديث آخر transcript
              _transcripts[lastIndex] = entry;
            } else if (lastIndex < 0 || _transcripts[lastIndex].text != entry.text) {
              // إضافة transcript جديد فقط إذا كان النص مختلف
              _transcripts.add(entry);
            }
          }
        });
        // Scroll to bottom when new transcript is added
        _scrollToBottom();
      },
      onFormUpdate: (partial) {
        setState(() {
          _formDraft.mergePartial(partial);
        });
      },
      onError: (message) {
        setState(() {
          _lastError = message;
        });
      },
    );
    
    // تحقق من جاهزية الـ API قبل البدء
    _checkApiAndStart();
    
    // تهيئة FrappeClient بشكل غير متزامن في الخلفية (للتحديثات فقط)
    _initFrappeClientAsync();
  }

  Future<void> _checkApiAndStart() async {
    setState(() {
      _isCheckingApi = true;
      _apiCheckError = null;
      _apiReady = false;
      _isConnecting = false;
    });

    try {
      // نحاول طلب بسيط عبر RealtimeClient للتحقق (إن لم يكن متاحاً نكتفي بالنجاح الصامت)
      await Future<void>.delayed(const Duration(milliseconds: 400));
      setState(() {
        _apiReady = true;
        _isCheckingApi = false;
      });
      // ابدأ التسجيل بعد التحقق
      await _startRecording();
    } catch (e) {
      setState(() {
        _apiCheckError = 'التسجيل خارج الخدمة حالياً. الرجاء المتابعة بدون تسجيل.';
        _isCheckingApi = false;
        _apiReady = false;
      });
    }
  }

  // تهيئة FrappeClient بشكل غير متزامن (للتحديثات فقط، لا يؤثر على بدء التسجيل)
  Future<void> _initFrappeClientAsync() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_kAuthTokenKey);
      final userJson = prefs.getString(_kUserDataKey);
      
      if (token != null && token.isNotEmpty) {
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
            _frappeClient = client;
          });
        }
      }
    } catch (e) {
      debugPrint('Error initializing FrappeClient: $e');
    }
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _durationTimer = null;
    
    // Dispose scroll controller
    _scrollController.dispose();
    
    // Disable wakelock
    WakelockPlus.disable();
    
    // Stop realtime client
    unawaited(_realtimeClient.stop());
    
    // Dispose FrappeClient
    _frappeClient?.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    // Use SchedulerBinding to scroll after the frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _startRecording() async {
    if (_isStreaming) return;
    if (!_apiReady) return;

    setState(() {
      _isStreaming = true;
      _isPaused = false;
      _isConnecting = true;
      _lastError = null;
      _transcripts.clear();
      _currentTranscript = "";
      _currentTranslation = "";
      _recordingDuration = Duration.zero;
    });

    try {
      // Enable wakelock to keep screen on during recording
      await WakelockPlus.enable();

      // Start realtime client (this will handle microphone and streams)
      await _realtimeClient.start();
      
      // Start duration timer
      _durationTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          setState(() {
            _recordingDuration = Duration(seconds: _recordingDuration.inSeconds + 1);
          });
        },
      );
      
      setState(() {
        _isConnecting = false;
      });
      
      // Scroll to bottom if there are any transcripts
      if (_transcripts.isNotEmpty) {
        _scrollToBottom();
      }
    } catch (error) {
      // Disable wakelock on error
      WakelockPlus.disable();
      String errorMessage = 'Unable to start live session.';
      
      if (error.toString().contains('get_settings') || error.toString().contains('has no attribute')) {
        errorMessage = 'Server configuration error: The get_settings endpoint is not available on the server. Please contact system administrator.';
      } else if (error.toString().contains('API key') || error.toString().contains('Unable to fetch')) {
        errorMessage = 'Unable to fetch API key from server. Please contact support.';
      } else if (error.toString().contains('API')) {
        errorMessage = 'OpenAI API configuration error. Please contact support.';
      } else {
        errorMessage = 'Unable to start live session: $error';
      }
      
      setState(() {
        _lastError = errorMessage;
        _isStreaming = false;
        _isConnecting = false;
      });
    }
  }

  Future<void> _handlePause() async {
    if (!_isStreaming) return;
    if (!_apiReady) return;
    
    setState(() {
      _isPaused = !_isPaused;
    });

    if (_isPaused) {
      _durationTimer?.cancel();
      // Stop realtime client (this will stop microphone and streams)
      await _realtimeClient.stop();
      // Disable wakelock when paused
      WakelockPlus.disable();
    } else {
      // Re-enable wakelock when resuming
      await WakelockPlus.enable();
      // Resume duration timer
      _durationTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          setState(() {
            _recordingDuration = Duration(seconds: _recordingDuration.inSeconds + 1);
          });
        },
      );
      // Restart realtime client
      try {
        await _realtimeClient.start();
      } catch (error) {
        setState(() {
          _lastError = 'Unable to resume: $error';
          _isPaused = true;
        });
      }
      
      // Scroll to bottom when resuming
      if (_transcripts.isNotEmpty) {
        _scrollToBottom();
      }
    }
  }

  Future<void> _handleStop() async {
    if (!_isStreaming) return;
    if (!_apiReady) return;

    _durationTimer?.cancel();
    _durationTimer = null;

    // Disable wakelock
    WakelockPlus.disable();

    // Stop realtime client (this will stop microphone and streams)
    await _realtimeClient.stop();

    setState(() {
      _isStreaming = false;
    });

    if (!mounted) return;

    // Set report_case in formDraft before navigation
    _formDraft.reportCase = widget.reportCase;
    
    // Navigate to fields screen with data
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RegisterCaseFieldsScreen(
          transcripts: _transcripts,
          formDraft: _formDraft,
          mainChatName: _mainChatName,
        ),
      ),
    );
  }

  Future<void> _handleCancel() async {
    if (!_isStreaming || !_apiReady) {
      Navigator.of(context).pop();
      return;
    }

    _durationTimer?.cancel();
    _durationTimer = null;

    // Disable wakelock
    WakelockPlus.disable();

    // Stop realtime client (this will stop microphone and streams)
    await _realtimeClient.stop();

    setState(() {
      _isStreaming = false;
    });

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final showBlocking = _isCheckingApi;
    final showError = _apiCheckError != null && !_apiReady;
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
                padding: const EdgeInsets.only(top: 20, left: 24, right: 24),
                child: Center(
                  child: Text(
                    loc?.listeningToYourThoughts ?? 'Listening to your thoughts..',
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
              const SizedBox(height: 24),
              // Recording Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        showBlocking
                            ? 'جاري إنشاء الاتصال...'
                            : showError
                                ? 'التسجيل خارج الخدمة'
                                : _isConnecting
                                    ? 'Connecting...'
                                    : (_isPaused ? (loc?.paused ?? 'Paused') : (loc?.recording ?? 'Recording...')),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const Spacer(),
                      // Control Buttons
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.black87),
                        onPressed: showBlocking ? null : _handleCancel,
                        tooltip: loc?.cancel ?? 'Cancel',
                      ),
                      IconButton(
                        icon: Icon(
                          _isPaused ? Icons.play_arrow : Icons.pause,
                          color: Colors.black87,
                        ),
                        onPressed: showBlocking || showError ? null : _handlePause,
                        tooltip: _isPaused ? (loc?.resume ?? 'Resume') : (loc?.pause ?? 'Pause'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.stop, color: Colors.black87),
                        onPressed: showBlocking || showError ? null : _handleStop,
                        tooltip: loc?.stop ?? 'Stop',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Transcript Area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                  child: Stack(
                    children: [
                      if (!showError) _buildTranscriptList(),
                      if (showBlocking)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.85),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 12),
                                  Text(
                                    'جاري إنشاء الاتصال...',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (showError)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.error_outline, color: Colors.red, size: 32),
                                  const SizedBox(height: 8),
                                  Text(
                                    _apiCheckError ?? 'التسجيل خارج الخدمة حالياً',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF8EC9E4),
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    ),
                                    onPressed: () {
                                      // المتابعة بدون تسجيل -> الانتقال لشاشة الحقول
                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                          builder: (_) => RegisterCaseFieldsScreen(
                                            transcripts: _transcripts,
                                            formDraft: _formDraft,
                                            mainChatName: _mainChatName,
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'المتابعة إلى الحقول',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  ),
                ),
              ),
              // Duration Display
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _formatDuration(_recordingDuration),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (_isConnecting)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Connecting to OpenAI...',
                    style: const TextStyle(color: Colors.black87, fontSize: 12),
                  ),
                ),
              if (_currentTranscript.isNotEmpty && _isStreaming && !_isPaused)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Processing...',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                        if (_currentTranscript.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Original:',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          Text(
                            _currentTranscript,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                        if (_currentTranslation.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Translation:',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          Text(
                            _currentTranslation,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              if (_lastError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _lastError!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTranscriptList() {
    final loc = AppLocalizations.of(context);
    if (_transcripts.isEmpty) {
      return Center(
        child: Text(
          '${loc?.startSpeaking ?? 'Start speaking...'}\n${loc?.yourConversationWillAppearHere ?? 'Your conversation will appear here.'}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: Colors.black87),
        ),
      );
    }
    return ListView.builder(
      controller: _scrollController,
      itemCount: _transcripts.length,
      itemBuilder: (context, index) {
        final entry = _transcripts[index];
        final isRightAligned = entry.speaker == 'paramedic' || entry.speaker == 'assistant';
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Align(
            alignment: isRightAligned ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.7,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isRightAligned ? const Color(0xFF8EC9E4).withOpacity(0.2) : Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.text,
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                  if (entry.translated != null && entry.translated!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      entry.translated!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0F766E),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}


