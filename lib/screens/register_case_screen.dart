/**
 * @Screen Purpose:
 *   Legacy case registration screen with audio recording (may be deprecated in favor of
 *   RegisterCaseRecordingScreen). Records audio, streams to transcription service, and
 *   displays transcripts. Provides basic case registration functionality.
 * 
 * @Called by:
 *   - (Potentially unused - check if still referenced)
 * 
 * @Calls:
 *   - (No navigation found - may be incomplete or deprecated)
 * 
 * @Important Functionalities:
 *   - Audio recording with microphone
 *   - Real-time transcription streaming
 *   - Transcript display
 *   - Form data extraction from conversation
 *   - Recording start/stop controls
 *   - Error handling
 */
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/main_chat_payload.dart';
import '../services/frappe_client.dart';
import '../services/realtime_client.dart';
import '../config/app_config.dart';
import '../utils/error_translator.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class RegisterCaseScreen extends StatefulWidget {
  const RegisterCaseScreen({super.key});

  @override
  State<RegisterCaseScreen> createState() => _RegisterCaseScreenState();
}

class _RegisterCaseScreenState extends State<RegisterCaseScreen> {
  FlutterSoundRecorder? _recorder;  // Changed from AudioRecorder to FlutterSoundRecorder
  late final RealtimeClient _realtimeClient;
  FrappeClient? _frappeClient;

  bool _isStreaming = false;
  bool _isAwaitingResponse = false;
  String? _lastError;
  bool _isSaving = false;

  final List<TranscriptEntry> _transcripts = [];
  final MainChatPayload _formDraft = MainChatPayload();

  Timer? _chunkTimer;

  @override
  void initState() {
    super.initState();
    _realtimeClient = RealtimeClient(
      onTranscript: (entry) {
        setState(() {
          _transcripts.add(entry);
        });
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
    _initFrappeClient();
    // Don't create AudioRecorder here - create it lazily when needed
  }

  @override
  void dispose() {
    _chunkTimer?.cancel();
    // flutter_sound requires closing the recorder
    if (_recorder != null) {
      _recorder!.closeRecorder();
    }
    unawaited(_realtimeClient.stop());
    super.dispose();
  }

  /// Lazy initialization of FlutterSoundRecorder
  /// Creates the recorder only when actually needed (when user starts recording)
  /// This prevents the plugin from initializing during app startup, which was causing crashes
  Future<FlutterSoundRecorder> _getRecorder() async {
    if (_recorder == null) {
      try {
        debugPrint("🎤 Initializing FlutterSoundRecorder...");
        _recorder = FlutterSoundRecorder();
        
        // Open the recorder (required before use)
        await _recorder!.openRecorder();
        
        debugPrint("✅ FlutterSoundRecorder initialized successfully");
      } catch (e, stackTrace) {
        debugPrint("❌ Error initializing FlutterSoundRecorder: $e");
        debugPrint("Stack trace: $stackTrace");
        // Re-throw to let caller handle the error
        rethrow;
      }
    }
    return _recorder!;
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
  }

  Future<void> _handleStart() async {
    if (_isStreaming) return;

    setState(() {
      _isStreaming = true;
      _isAwaitingResponse = false;
      _lastError = null;
      _transcripts.clear();
    });

    try {
      // Initialize recorder lazily here - only when user actually wants to record
      final recorder = await _getRecorder();
      
      // flutter_sound doesn't have hasPermission, we use permission_handler via _realtimeClient
      // Permission check is handled in _realtimeClient.start()

      await _realtimeClient.start();

      await _startNewRecording();
      _chunkTimer = Timer.periodic(
        const Duration(seconds: 6),
        (_) => _flushCurrentRecording(),
      );
    } catch (error) {
      debugPrint("❌ Error starting recording: $error");
      setState(() {
        _lastError = 'Unable to start live session.';
        _isStreaming = false;
      });
    }
  }

  Future<void> _startNewRecording() async {
    final recorder = await _getRecorder();  // Get recorder via lazy getter
    final tempDirPath = Directory.systemTemp.path;
    final fileName = 'case_${DateTime.now().millisecondsSinceEpoch}.m4a';
    final fullPath = '$tempDirPath/$fileName';
    
    // flutter_sound uses different API
    await recorder.startRecorder(
      toFile: fullPath,
      codec: Codec.aacADTS,  // For .m4a files, use AAC. For PCM, use Codec.pcm16
      bitRate: 256000,
      sampleRate: 16000,
    );
  }

  Future<void> _flushCurrentRecording({bool finalFlush = false}) async {
    final recorder = await _getRecorder();  // Get recorder via lazy getter
    
    // flutter_sound uses property, not method
    if (!recorder.isRecording) {
      return;
    }
    
    try {
      setState(() {
        _isAwaitingResponse = true;
      });
      
      // flutter_sound returns the path directly (not nullable)
      final path = await recorder.stopRecorder();
      
      if (path != null && path.isNotEmpty) {
        final bytes = await File(path).readAsBytes();
        final base64Audio = base64Encode(bytes);
        await _realtimeClient.flushRecording(base64Audio);
      }
      
      if (!finalFlush && _isStreaming) {
        await _startNewRecording();
      }
    } catch (e) {
      debugPrint("❌ Error flushing recording: $e");
      setState(() {
        _lastError = 'Unable to process live audio chunk.';
      });
    } finally {
      setState(() {
        _isAwaitingResponse = false;
      });
    }
  }

  Future<void> _handleStop() async {
    if (!_isStreaming) return;

    _chunkTimer?.cancel();
    _chunkTimer = null;

    await _flushCurrentRecording(finalFlush: true);
    await _realtimeClient.stop();

    setState(() {
      _isStreaming = false;
      _isAwaitingResponse = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasCaseData = _formDraft.toJson().isNotEmpty;

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: const [
                    BackButton(color: Colors.black87),
                    SizedBox(width: 4),
                    Text(
                      'Register Case',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'التسجيل الحي',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'ابدأ التسجيل لوصف الحالة، وسيقوم النظام بالترجمة والتعبئة التلقائية للحقول.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isStreaming ? const Color(0xFFB91C1C) : const Color(0xFF0F172A),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: _isStreaming ? _handleStop : _handleStart,
                  child: Text(
                    _isStreaming ? 'إيقاف التسجيل' : 'بدء التسجيل',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (_isAwaitingResponse)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'جاري معالجة الصوت...',
                    style: TextStyle(color: Colors.black87, fontSize: 12),
                  ),
                ),
              if (_lastError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _lastError!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Expanded(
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
                          child: _buildTranscriptList(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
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
                          child: _buildCasePreview(hasCaseData),
                        ),
                      ),
                              const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.save_outlined, size: 20),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F172A),
                            minimumSize: const Size.fromHeight(44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          onPressed: !_isSaving && hasCaseData && _frappeClient != null
                              ? _handleSaveCase
                              : null,
                          label: Text(
                            _isSaving ? 'جاري الحفظ...' : 'حفظ الحالة في النظام',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
      final data = _formDraft.toJson();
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
    } on FrappeAuthException catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _lastError = translateErrorMessage(e.message, loc);
      });
    } catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _lastError = loc?.unableToSaveCase ?? 'Failed to save case. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildTranscriptList() {
    if (_transcripts.isEmpty) {
      return const Center(
        child: Text(
          'اضغط على زر بدء التسجيل وابدأ بالتحدث.\nسيظهر هنا نص المحادثة والترجمة.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.black87),
        ),
      );
    }
    return ListView.builder(
      itemCount: _transcripts.length,
      itemBuilder: (context, index) {
        final entry = _transcripts[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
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
              const SizedBox(height: 2),
              Text(
                entry.text,
                style: const TextStyle(fontSize: 14, color: Colors.black87),
              ),
              if (entry.translated != null && entry.translated!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  entry.translated!,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF0F766E)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCasePreview(bool hasCaseData) {
    if (!hasCaseData) {
      return const Center(
        child: Text(
          'بعد أن يجمع المساعد بيانات كافية، ستظهر الحقول هنا لمراجعتها.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.black87),
        ),
      );
    }

    final data = _formDraft.toJson();

    Widget row(String label, String key) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              flex: 2,
              child: Text(
          label,
          style: const TextStyle(
                  fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                data[key] ?? '—',
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13, color: Colors.black87),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row('اسم المريض', 'name1'),
          row('العمر', 'age'),
          row('الضغط', 'blood_pressure'),
          row('نسبة الأكسجين', 'spo2'),
          row('معلومات المريض', 'patient_information'),
          row('رقم الجوال', 'caller_phone'),
          row('الموقع', 'location'),
        ],
          ),
    );
  }
}

