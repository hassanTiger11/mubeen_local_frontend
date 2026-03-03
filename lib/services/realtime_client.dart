import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:web_socket_channel/io.dart';
import 'dart:io';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:http/http.dart' as http;

class TranscriptEntry {
  TranscriptEntry({
    required this.speaker,
    required this.text,
    this.translated,
    this.sourceLanguage,
    this.targetLanguage,
  });

  final String speaker; // 'paramedic' | 'patient' | 'assistant'
  final String text;
  final String? translated;
  final String? sourceLanguage;
  final String? targetLanguage;
}

typedef TranscriptCallback = void Function(TranscriptEntry entry);
typedef FormUpdateCallback = void Function(Map<String, dynamic> partial);
typedef ErrorCallback = void Function(String message);
typedef TranslationUpdateCallback = void Function(String translation);

class RealtimeClient {
  RealtimeClient({
    required this.onTranscript,
    required this.onFormUpdate,
    required this.onError,
    this.onTranslationUpdate,
    String? apiKey,
    String? promptTranslation,
    String? paramedicLang,
    String? patientLang,
  }) : _cachedApiKey = apiKey,
       _cachedPromptTranslation = promptTranslation,
       _paramedicLang = paramedicLang ?? 'ar',
       _patientLang = (patientLang == 'auto' || patientLang == null) ? 'auto' : patientLang;

  String? _cachedApiKey; // API key المحفوظ من الشاشة الأولى
  String? _cachedPromptTranslation; // Translation prompt من settings
  final String _paramedicLang; // لغة المسعف المختارة
  final String _patientLang; // لغة المصاب المختارة ('auto' للكشف التلقائي)
  final TranscriptCallback onTranscript;
  final FormUpdateCallback onFormUpdate;
  final ErrorCallback onError;
  final TranslationUpdateCallback? onTranslationUpdate;

  FlutterSoundRecorder? _recorder;  // Changed from AudioRecorder to FlutterSoundRecorder
  WebSocketChannel? _transcribeChannel; // STREAM A - Transcription
  WebSocketChannel? _translateChannel; // STREAM B - Translation
  StreamSubscription<Uint8List>? _audioStreamSubscription;
  Timer? _audioChunkTimer;  // Timer for reading audio chunks from file
  File? _tempAudioFile;  // Temporary file for recording
  int _lastReadPosition = 0;  // Track position in file for chunk reading

  bool _isActive = false;
  bool _isConnecting = false;

  String _lastDetectedLang = '';
  String _lastTargetLang = '';

  String _fullTranscript = "";
  String _originalTranscript = ""; // النص الأصلي قبل التحويل (للاكتشاف الصحيح للغة)
  String _currentTranslation = "";

  bool get isActive => _isActive;
  bool get isConnecting => _isConnecting;

  Future<bool> _ensureMic() async {
  // Check current status
  PermissionStatus status = await Permission.microphone.status;

  // Request permission - THIS SHOWS NATIVE iOS DIALOG
  if (status.isDenied) {
    status = await Permission.microphone.request();
    return status.isGranted;
  }
  
  if (status.isGranted) {
    return true;
  }
  
  // If permanently denied, we need to guide user to Settings
  if (status.isPermanentlyDenied) {
    // Note: You can't programmatically open Settings from a service class
    // You'd need to pass a BuildContext or use a callback
    throw Exception('Microphone permission is permanently denied. Please enable it in Settings.');
  }
  
  
  return false;
}

  // --------------------------------------------------------------------------
  // START STREAM A: REAL-TIME AUDIO TRANSCRIPTION PIPELINE
  // --------------------------------------------------------------------------
  Future<void> _startTranscriptionStream() async {
    if (_cachedApiKey == null || _cachedApiKey!.isEmpty) {
      throw Exception('مفتاح OpenAI API مطلوب');
    }

    final uri = Uri.parse(
      "wss://api.openai.com/v1/realtime?intent=transcription",
    );

    _transcribeChannel = IOWebSocketChannel.connect(
      uri,
      headers: {"Authorization": "Bearer $_cachedApiKey"},
    );

    debugPrint('🔌 Transcription stream connected');

    // بناء prompt للتفريغ يذكر أن اللغة يجب أن تكون إحدى اللغتين المحددة
    String transcriptionPrompt = '';
    if (_patientLang == 'auto') {
      // إذا كان الكشف تلقائي، نذكر فقط لغة المسعف
      final paramedicLangName = _getLanguageName(_paramedicLang);
      transcriptionPrompt = 'You are transcribing a medical emergency conversation. '
          'The paramedic speaks $paramedicLangName. '
          'Transcribe the audio accurately in the spoken language. '
          'If the language is not $paramedicLangName, transcribe it in its actual language. '
          'Do not translate, only transcribe.';
    } else {
      // إذا كانت اللغات محددة، نذكر اللغتين
      final paramedicLangName = _getLanguageName(_paramedicLang);
      final patientLangName = _getLanguageName(_patientLang);
      transcriptionPrompt = 'You are transcribing a medical emergency conversation. '
          'The conversation is between a paramedic and a patient. '
          'The paramedic speaks $paramedicLangName. '
          'The patient speaks $patientLangName. '
          'Transcribe the audio accurately in one of these two languages ONLY: $paramedicLangName or $patientLangName. '
          'Do not transcribe in any other language. Do not translate, only transcribe.';
    }

    // Official -- transcription-only session
    final sessionUpdate = {
      "type": "session.update",
      "session": {
        "type": "transcription",
        "audio": {
          "input": {
            "format": {"type": "audio/pcm", "rate": 24000},
            "noise_reduction": {
              "type": "far_field"
            },
            "transcription": {
              "model": "gpt-4o-transcribe",
              "prompt": transcriptionPrompt,
            },
            "turn_detection": {
              "type": "server_vad",
              "threshold": 0.5,
              "prefix_padding_ms": 300,
              "silence_duration_ms": 500,
            },
          },
        },
        "include": ["item.input_audio_transcription.logprobs"],
      },
    };

    _transcribeChannel!.sink.add(jsonEncode(sessionUpdate));
    debugPrint('📤 Session update sent to transcription stream');

    _transcribeChannel!.stream.listen(
      (msg) {
        try {
          final data = jsonDecode(msg);
          final type = data["type"] as String?;

          if (type == "conversation.item.input_audio_transcription.completed") {
            final text = data["transcript"] ?? "";
            if (text.isNotEmpty) {
              // حفظ النص الأصلي لاكتشاف اللغة بشكل صحيح
              _originalTranscript = text;
              
              // اكتشاف اللغة الفعلية للمتحدث أولاً
              _detectLanguageQuickly(text).then((detectedLang) async {
                debugPrint('🔍 Quick language detection: $detectedLang');
                
                // تطابق اللغة المكتشفة مع اللغات المحددة
                final matchedLang = _matchLanguage(detectedLang);
                debugPrint('✅ Matched language: $matchedLang');
                
                // إذا كانت لغة المصاب هي "هندي" والمتحدث هو المصاب (يتحدث بالهندي/أوردو)
                // نحول النص من أوردو إلى Devanagari
                debugPrint('🔍 Conversion check: _patientLang=$_patientLang, matchedLang=$matchedLang');
                if (_patientLang == 'hi' && (matchedLang == 'hi' || matchedLang == 'ur')) {
                  // المتحدث يتحدث بالهندي/أوردو → نحول النص
                  debugPrint('🔄 Converting text from Urdu to Hindi Devanagari...');
                  final convertedText = await _convertToHindiScriptIfNeeded(text);
                  _fullTranscript = convertedText;
                  if (convertedText != text) {
                    debugPrint('✅ Transcription done (converted to Hindi Devanagari): $convertedText');
                    debugPrint('🔄 Original (Urdu script): $text');
                  } else {
                    debugPrint('✅ Transcription done (already in Hindi Devanagari): $text');
                  }
            } else {
                  // المتحدث ليس المصاب أو اللغة ليست هندي → لا نحول النص
                  _fullTranscript = text;
                  debugPrint('✅ Transcription done: $text (no conversion needed, _patientLang=$_patientLang, matchedLang=$matchedLang)');
                }
                
                _sendForTranslation(); // سيتم تنفيذه بشكل async
              });
            }
          }
        } catch (e) {
          debugPrint('❌ Transcription stream error: $e');
        }
      },
      onError: (e) {
        debugPrint('❌ Transcription stream error: $e');
        onError('Transcription stream error: $e');
      },
      onDone: () {
        debugPrint('🔌 Transcription stream closed');
      },
    );
  }

  /// Lazy initialization of FlutterSoundRecorder
  /// Creates the recorder only when actually needed (when starting microphone)
  /// This prevents the plugin from initializing during app startup, which was causing crashes
  Future<FlutterSoundRecorder> _getRecorder() async {
    if (_recorder == null) {
      try {
        debugPrint("🎤 Initializing FlutterSoundRecorder in RealtimeClient...");
        _recorder = FlutterSoundRecorder();
        
        // Open the recorder (required before use)
        await _recorder!.openRecorder();
        
        debugPrint("✅ FlutterSoundRecorder initialized successfully in RealtimeClient");
      } catch (e, stackTrace) {
        debugPrint("❌ Error initializing FlutterSoundRecorder in RealtimeClient: $e");
        debugPrint("Stack trace: $stackTrace");
        // Re-throw to let caller handle the error
        rethrow;
      }
    }
    return _recorder!;
  }

  // --------------------------------------------------------------------------
  // START RECORDING MICROPHONE → SEND PCM AUDIO INTO STREAM A
  // --------------------------------------------------------------------------
  // NOTE: flutter_sound doesn't have direct streaming like record package.
  // We use a workaround: record to a temporary file and read chunks periodically.
  // This is not ideal for real-time streaming but works as a workaround.
  Future<void> _startMicrophone() async {
    if (!await _ensureMic()) {
      throw Exception('إذن الميكروفون مطلوب');
    }

    final recorder = await _getRecorder();  // Get recorder via lazy getter
    
    // flutter_sound doesn't have hasPermission, we use permission_handler via _ensureMic()
    // Permission check is already done above

    // Create temporary file for recording
    final tempDir = Directory.systemTemp;
    _tempAudioFile = File('${tempDir.path}/realtime_stream_${DateTime.now().millisecondsSinceEpoch}.pcm');
    _lastReadPosition = 0;

    // Start recording to file in PCM16 format
    await recorder.startRecorder(
      toFile: _tempAudioFile!.path,
      codec: Codec.pcm16,
      sampleRate: 24000,
      numChannels: 1,
    );

    debugPrint('🎤 Microphone recording started (flutter_sound workaround)');

    // Read file in chunks periodically and send to WebSocket
    // This is a workaround - not truly real-time but functional
    _audioChunkTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      if (_transcribeChannel == null || !_isActive || _tempAudioFile == null) {
        timer.cancel();
        return;
      }
      
      try {
        if (await _tempAudioFile!.exists()) {
          final fileSize = await _tempAudioFile!.length();
          if (fileSize > _lastReadPosition) {
            // Read new data from file
            final randomAccessFile = await _tempAudioFile!.open();
            await randomAccessFile.setPosition(_lastReadPosition);
            final newData = await randomAccessFile.read(fileSize - _lastReadPosition);
            await randomAccessFile.close();
            
            if (newData.isNotEmpty) {
              final base64Audio = base64Encode(newData);
              final audioEvent = {
                "type": "input_audio_buffer.append",
                "audio": base64Audio,
              };
              _transcribeChannel!.sink.add(jsonEncode(audioEvent));
              _lastReadPosition = fileSize;
            }
          }
        }
      } catch (e) {
        debugPrint('❌ Error reading audio chunk: $e');
        timer.cancel();
      }
    });
  }

  // --------------------------------------------------------------------------
  // STREAM B: TEXT TRANSLATOR (NO AUDIO)
  // --------------------------------------------------------------------------
  Future<void> _startTranslationStream() async {
    if (_cachedApiKey == null || _cachedApiKey!.isEmpty) {
      throw Exception('مفتاح OpenAI API مطلوب');
    }

    final uri = Uri.parse("wss://api.openai.com/v1/realtime?model=gpt-realtime");

    _translateChannel = IOWebSocketChannel.connect(
      uri,
      headers: {"Authorization": "Bearer $_cachedApiKey"},
    );

    debugPrint('🔌 Translation stream connected');

    _translateChannel!.stream.listen(
      (msg) {
        try {
          final data = jsonDecode(msg);
          final type = data["type"] as String?;

          // Translation output appears ONLY here
          if (type == "response.output_text.done") {
            final text = data["text"] ?? "";
            if (text.isNotEmpty) {
              _currentTranslation = text;
              debugPrint('✅ Translation done: $text');
              _addToConversation();
            }
          } else if (type == "response.output_text.delta") {
            final delta = data["delta"] ?? "";
            if (delta.isNotEmpty) {
              _currentTranslation += delta;
              debugPrint('📝 Translation delta: $delta');
              // تحديث الترجمة مباشرة للواجهة بدون استدعاء onTranscript (للسرعة)
              onTranslationUpdate?.call(_currentTranslation);
            }
          }
        } catch (e) {
          debugPrint('❌ Translation stream error: $e');
        }
      },
      onError: (e) {
        debugPrint('❌ Translation stream error: $e');
        onError('Translation stream error: $e');
      },
      onDone: () {
        debugPrint('🔌 Translation stream closed');
      },
    );
  }

  // --------------------------------------------------------------------------
  // Send transcript text to translator - detect language and determine translation direction
  // --------------------------------------------------------------------------
  Future<void> _sendForTranslation() async {
    if (_translateChannel == null) {
      debugPrint("⚠️ Translation stream not started");
      return;
    }

    final transcript = _fullTranscript.trim();
    if (transcript.isEmpty) return;

    // مسح الترجمة السابقة عند بدء ترجمة جديدة
    _currentTranslation = "";
    onTranslationUpdate?.call("");

    // 1️⃣ اكتشاف اللغة الفعلية من النص الأصلي (قبل التحويل) لضمان الدقة
    // استخدام النص الأصلي لاكتشاف اللغة بدلاً من النص المحول
    final textForDetection = _originalTranscript.isNotEmpty ? _originalTranscript.trim() : transcript;
    final detectedLang = await _detectLanguageWithAI(textForDetection);
    debugPrint('🔍 Detected language: $detectedLang');
    
    // 2️⃣ تطابق اللغة المكتشفة مع اللغات المحددة (لحل مشكلة ur vs hi مثلاً)
    final matchedLang = _matchLanguage(detectedLang);
    debugPrint('✅ Matched language: $matchedLang (from detected: $detectedLang)');
    
    // 3️⃣ تحديد المتحدث واتجاه الترجمة
    String sourceLang;
    String targetLang;
    
    if (_patientLang == 'auto') {
      // كشف تلقائي: نستخدم اللغة المكتشفة كمصدر ونترجم للغة المسعف
      if (matchedLang == _paramedicLang) {
        // المتحدث هو المسعف → نترجم للغة المكتشفة (المصاب)
        // لكن في حالة auto، نحتاج لمعرفة لغة المصاب أولاً
        // لذلك نستخدم الافتراض: المسعف → المصاب (لكن لا نعرف لغة المصاب بعد)
        sourceLang = _paramedicLang;
        // في حالة auto، نستخدم اللغة المكتشفة كهدف (إذا كانت مختلفة عن المسعف)
        targetLang = matchedLang != _paramedicLang ? matchedLang : 'en'; // fallback
        debugPrint('👨‍⚕️ Auto-detect: Paramedic ($sourceLang) → Detected Patient Language ($targetLang)');
      } else {
        // المتحدث هو المصاب (لغة مختلفة عن المسعف) → نترجم للغة المسعف
        sourceLang = matchedLang;
        targetLang = _paramedicLang;
        debugPrint('🏥 Auto-detect: Patient ($sourceLang) → Paramedic ($targetLang)');
      }
    } else {
      // اللغات محددة مسبقاً
      if (matchedLang == _paramedicLang) {
        // المتحدث هو المسعف → ترجم للغة المصاب
        sourceLang = _paramedicLang;
        targetLang = _patientLang;
        debugPrint('👨‍⚕️ Speaker: Paramedic ($sourceLang) → Patient ($targetLang)');
      } else if (matchedLang == _patientLang) {
        // المتحدث هو المصاب → ترجم للغة المسعف
        sourceLang = _patientLang;
        targetLang = _paramedicLang;
        debugPrint('🏥 Speaker: Patient ($sourceLang) → Paramedic ($targetLang)');
      } else {
        // اللغة المكتشفة غير مطابقة تماماً بعد التطابق
        // هذا يعني أن اللغة المكتشفة ليست من اللغات المحددة
        // نستخدم الافتراض: نفترض أن المتحدث هو المسعف
        sourceLang = _paramedicLang;
        targetLang = _patientLang;
        debugPrint('⚠️ Unknown speaker language "$matchedLang", defaulting to Paramedic ($sourceLang) → Patient ($targetLang)');
      }
    }
    
    debugPrint('🌐 Translation direction: $sourceLang → $targetLang');

    // 1️⃣ Insert the text as a conversation item
    final itemEvent = {
      "type": "conversation.item.create",
      "item": {
        "type": "message",
        "role": "user",
        "content": [
          {"type": "input_text", "text": transcript},
        ],
      },
    };

    debugPrint('📤 Sending transcript for translation: $transcript');
    _translateChannel!.sink.add(jsonEncode(itemEvent));

    // 2️⃣ Request a model-generated translation with selected languages
    final sourceLangName = _getLanguageName(sourceLang);
    final targetLangName = _getLanguageName(targetLang);
    
    // استخدام prompt من settings إذا كان موجوداً، وإلا استخدام الافتراضي
    String instructions;
    if (_cachedPromptTranslation != null && _cachedPromptTranslation!.isNotEmpty) {
      // استبدال المتغيرات في prompt المخصص
      instructions = _cachedPromptTranslation!
          .replaceAll('{detectedLangName}', sourceLangName)
          .replaceAll('{targetLangName}', targetLangName)
          .replaceAll('{detectedLang}', sourceLang)
          .replaceAll('{targetLang}', targetLang);
    } else {
      // الـ prompt الافتراضي
      instructions = "You are a real-time medical translator. The text is in $sourceLangName. "
          "Translate it to $targetLangName. "
          "Maintain medical terminology accuracy. "
          "Return ONLY the translation, no explanations, no source language mention, just the translated text.";
    }
    
    final responseEvent = {
      "type": "response.create",
      "response": {
        "output_modalities": ["text"],
        "instructions": instructions,
      },
    };

    _translateChannel!.sink.add(jsonEncode(responseEvent));
    
    // حفظ اللغات المكتشفة للاستخدام لاحقاً
    _lastDetectedLang = sourceLang;
    _lastTargetLang = targetLang;
  }

  // كشف اللغة باستخدام AI - سريع جداً مع تحسين للتمييز بين الهندي والأوردو
  Future<String> _detectLanguageWithAI(String text) async {
    if (text.trim().isEmpty) return 'en';
    if (_cachedApiKey == null || _cachedApiKey!.isEmpty) return 'en';
    
    try {
      // بناء prompt محسّن للتمييز بين اللغات المتشابهة
      final selectedLangs = '${_paramedicLang},${_patientLang}';
      final systemPrompt = 'You are a language detection expert. Identify the language of the given text and return ONLY the ISO 639-1 language code. '
          'The text should match one of these languages: $selectedLangs. '
          'If the text could be either Hindi (hi) or Urdu (ur), choose based on the selected languages. '
          'Return only the code, nothing else.';
      
      // استخدام GPT-4o-mini للكشف السريع
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_cachedApiKey',
        },
        body: json.encode({
          'model': 'gpt-4o-mini',
          'messages': [
            {
              'role': 'system',
              'content': systemPrompt,
            },
            {
              'role': 'user',
              'content': 'What language is this text? Return only the ISO 639-1 code:\n\n$text',
            },
          ],
          'temperature': 0.1,
          'max_tokens': 5,
        }),
      ).timeout(const Duration(seconds: 2));

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final langCode = jsonResponse['choices'][0]['message']['content'] as String;
        final detected = langCode.trim().toLowerCase();
        debugPrint('🤖 AI detected language: $detected');
        return detected;
      }
    } catch (e) {
      debugPrint('⚠️ AI language detection failed: $e, using fallback');
    }
    
    // Fallback: كشف بسيط للغات الواضحة
    return _detectLanguageFallback(text);
  }

  // تحويل النص من أوردو (Arabic script) إلى هندي (Devanagari script) إذا لزم الأمر
  Future<String> _convertToHindiScriptIfNeeded(String text) async {
    // التحقق من نوع الحروف في النص
    final devanagariPattern = RegExp(r'[\u0900-\u097F]'); // Devanagari (Hindi)
    final arabicScriptPattern = RegExp(r'[\u0600-\u06FF]'); // Arabic script (Urdu/Arabic)
    
    final hasDevanagari = devanagariPattern.hasMatch(text);
    final hasArabicScript = arabicScriptPattern.hasMatch(text);
    
    // إذا كان النص بالفعل بحروف هندية (Devanagari)، لا نحتاج للتحويل
    if (hasDevanagari && !hasArabicScript) {
      debugPrint('✅ Text is already in Hindi script (Devanagari)');
      return text;
    }
    
    // إذا كان النص بأحرف أوردو (Arabic script) وليس Devanagari، نحوله إلى هندي
    if (hasArabicScript && !hasDevanagari) {
      debugPrint('🔄 Converting Urdu script (Arabic) to Hindi script (Devanagari)...');
      
      if (_cachedApiKey == null || _cachedApiKey!.isEmpty) {
        debugPrint('⚠️ API key not available, returning original text');
        return text;
      }
      
      try {
        // استخدام AI لتحويل النص من أوردو (Arabic script) إلى هندي (Devanagari script)
        final response = await http.post(
          Uri.parse('https://api.openai.com/v1/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_cachedApiKey',
          },
          body: json.encode({
            'model': 'gpt-4o-mini',
            'messages': [
              {
                'role': 'system',
                'content': 'You are a language script converter. Convert the given Urdu text (written in Arabic/Persian script) to Hindi text (written in Devanagari script). '
                    'The text is in Urdu/Hindi language but written in Arabic/Persian script. Convert it to Hindi language written in Devanagari script. '
                    'Maintain the same meaning and medical terminology. Return ONLY the converted text in Devanagari script, nothing else, no explanations.',
              },
              {
                'role': 'user',
                'content': 'Convert this Urdu text (Arabic script) to Hindi (Devanagari script):\n\n$text',
              },
            ],
            'temperature': 0.1,
            'max_tokens': 500,
          }),
        ).timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final jsonResponse = json.decode(response.body);
          final convertedText = jsonResponse['choices'][0]['message']['content'] as String;
          final hindiText = convertedText.trim();
          debugPrint('✅ Converted to Hindi script (Devanagari): $hindiText');
          return hindiText;
        } else {
          debugPrint('⚠️ Conversion failed with status ${response.statusCode}, returning original text');
          return text;
        }
      } catch (e) {
        debugPrint('⚠️ Error converting to Hindi script: $e, returning original text');
        return text;
      }
    }
    
    // إذا لم يكن النص بأحرف أوردو أو هندية (مثل نص إنجليزي)، نرجعه كما هو
    debugPrint('ℹ️ Text is not in Arabic/Urdu script, returning as is');
    return text;
  }
  
  // كشف سريع للغة (بدون AI) للاستخدام قبل التحويل
  Future<String> _detectLanguageQuickly(String text) async {
    // استخدام fallback أولاً (سريع جداً)
    final fallbackLang = _detectLanguageFallback(text);
    
    // إذا كان النص يحتوي على حروف عربية، نحتاج للتمييز بين العربي والأوردو
    final arabicScriptPattern = RegExp(r'[\u0600-\u06FF]');
    if (arabicScriptPattern.hasMatch(text)) {
      // محاولة التمييز بين العربي والأوردو بناءً على الكلمات الشائعة
      // الأوردو يستخدم كلمات فارسية/هندية أكثر من العربي
      final urduIndicators = [
        'میں', 'ہے', 'ہیں', 'کے', 'کی', 'کو', 'سے', 'پر', 'میں', 'تک',
        'پانچ', 'منٹ', 'درد', 'ہو', 'رہا', 'ہے', 'ابھی', 'یہ', 'نو',
        'جلدی', 'کریے', 'پلیز', 'دائیں', 'ہاتھ', 'تکنے', 'سوج', 'گیا',
        'میرے', 'مجھے', 'بہت', 'آس', 'پاس', 'وزن', 'ڈال', 'سکتا'
      ];
      
      final arabicIndicators = [
        'أنا', 'هو', 'هي', 'هم', 'أنت', 'أنتم', 'في', 'على', 'من', 'إلى',
        'أين', 'متى', 'كيف', 'ماذا', 'لماذا', 'هل', 'ما', 'من', 'إلى',
        'الألم', 'القدم', 'الذراع', 'المستشفى', 'الدواء', 'الحساسية'
      ];
      
      int urduCount = 0;
      int arabicCount = 0;
      
      final lowerText = text.toLowerCase();
      for (final indicator in urduIndicators) {
        if (lowerText.contains(indicator.toLowerCase())) {
          urduCount++;
        }
      }
      for (final indicator in arabicIndicators) {
        if (lowerText.contains(indicator.toLowerCase())) {
          arabicCount++;
        }
      }
      
      debugPrint('🔍 Language indicators: Urdu=$urduCount, Arabic=$arabicCount');
      
      // إذا كانت هناك مؤشرات أوردو أكثر من العربي، نفترض أنه أوردو
      if (urduCount > arabicCount && urduCount > 0) {
        debugPrint('🔍 Detected as Urdu based on indicators');
        return 'ur';
      }
      
      // استخدام AI للكشف الدقيق أولاً (مهم جداً للتمييز بين العربي والأوردو)
      if (_cachedApiKey != null && _cachedApiKey!.isNotEmpty) {
        try {
          final aiLang = await _detectLanguageWithAI(text);
          debugPrint('🔍 AI detected: $aiLang');
          return aiLang;
        } catch (e) {
          debugPrint('⚠️ AI detection failed, using indicators: $e');
        }
      }
      
      // إذا كانت هناك مؤشرات أوردو أكثر من العربي، نفترض أنه أوردو
      if (urduCount > arabicCount && urduCount > 0) {
        debugPrint('🔍 Detected as Urdu based on indicators');
        return 'ur';
      }
      
      // إذا كانت لغة المصاب هندي والنص بحروف عربية، قد يكون أوردو
      if (_patientLang == 'hi' && arabicCount == 0) {
        debugPrint('🔍 Patient language is Hindi, text in Arabic script, assuming Urdu');
        return 'ur';
      }
      
      // إذا كانت لغة المسعف عربي والنص بحروف عربية، نفترض أنه عربي
      if (_paramedicLang == 'ar' && arabicCount > 0) {
        debugPrint('🔍 Paramedic language is Arabic, text in Arabic script, assuming Arabic');
        return 'ar';
      }
      
      // Fallback: إذا كان النص بحروف عربية، نفترض أنه عربي
      return 'ar';
    }
    
    // إذا كانت اللغة المكتشفة واضحة (هندي Devanagari)، نستخدمها مباشرة
    if (fallbackLang == 'hi') {
      return fallbackLang;
    }
    
    return fallbackLang;
  }

  // Fallback: كشف بسيط للغات الواضحة جداً
  String _detectLanguageFallback(String text) {
    final arabicPattern = RegExp(r'[\u0600-\u06FF]');
    final russianPattern = RegExp(r'[А-Яа-яЁё]');
    final chinesePattern = RegExp(r'[\u4e00-\u9fff]');
    final japanesePattern = RegExp(r'[\u3040-\u309F\u30A0-\u30FF]');
    final koreanPattern = RegExp(r'[\uAC00-\uD7AF]');
    final hindiPattern = RegExp(r'[\u0900-\u097F]');
    
    if (arabicPattern.hasMatch(text)) return 'ar';
    if (russianPattern.hasMatch(text)) return 'ru';
    if (chinesePattern.hasMatch(text)) return 'zh';
    if (japanesePattern.hasMatch(text)) return 'ja';
    if (koreanPattern.hasMatch(text)) return 'ko';
    if (hindiPattern.hasMatch(text)) return 'hi';
    
    // للغات التي تستخدم الحروف الإنجليزية، نعتمد على AI
    return 'en'; // افتراضي
  }
  
  // تطابق اللغة المكتشفة مع اللغات المحددة (لحل مشكلة ur vs hi مثلاً)
  String _matchLanguage(String detectedLang) {
    // إذا كان الكشف تلقائي للمصاب، نستخدم اللغة المكتشفة مباشرة
    if (_patientLang == 'auto') {
      // في حالة auto، نستخدم اللغة المكتشفة كما هي (ما لم تكن لغة المسعف)
      if (detectedLang == _paramedicLang) {
        return detectedLang;
      }
      // إذا كانت اللغة المكتشفة مختلفة عن لغة المسعف، نعتبرها لغة المصاب
      return detectedLang;
    }
    
    // إذا كانت اللغة المكتشفة تطابق إحدى اللغات المحددة، استخدمها
    if (detectedLang == _paramedicLang || detectedLang == _patientLang) {
      return detectedLang;
    }
    
    // معالجة حالات خاصة للغات المتشابهة (أوردو/هندي)
    // أوردو وهندي متشابهان جداً، لذا نربطهما ببعض
    // إذا اكتشف النظام "ur" لكن اللغة المحددة "hi" → نعتبرها "hi"
    if (detectedLang == 'ur' && (_paramedicLang == 'hi' || _patientLang == 'hi')) {
      debugPrint('🔄 Mapped Urdu → Hindi (because Hindi is selected)');
      return 'hi';
    }
    // إذا اكتشف النظام "hi" لكن اللغة المحددة "ur" → نعتبرها "ur"
    if (detectedLang == 'hi' && (_paramedicLang == 'ur' || _patientLang == 'ur')) {
      debugPrint('🔄 Mapped Hindi → Urdu (because Urdu is selected)');
      return 'ur';
    }
    
    // إذا لم نجد تطابق، نستخدم اللغة المكتشفة (سيتم التعامل معها في الخطوة التالية)
    debugPrint('⚠️ Detected language "$detectedLang" does not match selected languages (Paramedic: $_paramedicLang, Patient: $_patientLang)');
    return detectedLang;
  }

  String _getLanguageName(String code) {
    const names = {
      'ar': 'Arabic',
      'en': 'English',
      'fr': 'French',
      'es': 'Spanish',
      'de': 'German',
      'it': 'Italian',
      'pt': 'Portuguese',
      'ru': 'Russian',
      'zh': 'Chinese',
      'ja': 'Japanese',
      'ko': 'Korean',
      'tr': 'Turkish',
      'hi': 'Hindi',
      'ur': 'Urdu',
    };
    return names[code] ?? code;
  }


  void _addToConversation() {
    if (_fullTranscript.isEmpty || _currentTranslation.isEmpty) return;

    // استخدام اللغات المكتشفة من _sendForTranslation (يجب أن تكون محفوظة دائماً)
    String sourceLang;
    String targetLang;
    String speaker;
    
    if (_lastDetectedLang.isNotEmpty && _lastTargetLang.isNotEmpty) {
      // استخدام اللغات المحفوظة من _sendForTranslation
      sourceLang = _lastDetectedLang;
      targetLang = _lastTargetLang;
      
      // تحديد المتحدث بناءً على اللغة المصدر
      if (_patientLang == 'auto') {
        // في حالة auto، نحدد المتحدث بناءً على اللغة المكتشفة
        speaker = sourceLang == _paramedicLang ? 'paramedic' : 'patient';
      } else {
        // في حالة اللغات المحددة
        speaker = sourceLang == _paramedicLang ? 'paramedic' : 'patient';
      }
      
      debugPrint('💬 Using saved languages: $speaker ($sourceLang) → $targetLang');
    } else {
      // Fallback: إذا لم تكن اللغات محفوظة (يجب ألا يحدث هذا)
      debugPrint('⚠️ Warning: Languages not saved, using fallback detection');
      final detectedLang = _detectLanguageFallback(_fullTranscript);
      sourceLang = detectedLang;
      if (_patientLang == 'auto') {
        targetLang = (detectedLang == _paramedicLang ? 'en' : _paramedicLang); // fallback
      } else {
        targetLang = (detectedLang == _paramedicLang ? _patientLang : _paramedicLang);
      }
      speaker = sourceLang == _paramedicLang ? 'paramedic' : 'patient';
      debugPrint('💬 Fallback detection: $speaker ($sourceLang) → $targetLang');
    }

    // استخدام النص المناسب للعرض:
    // - إذا كان المتحدث هو المصاب ويتحدث بالهندي، نستخدم النص المحول (Devanagari) للعرض
    // - إذا كان المتحدث هو المسعف ويتحدث بالعربي، نستخدم النص الأصلي (عربي) للعرض
    String displayText;
    debugPrint('🔍 Display logic check: speaker=$speaker, sourceLang=$sourceLang, _patientLang=$_patientLang');
    debugPrint('🔍 Transcripts: _originalTranscript=${_originalTranscript.substring(0, _originalTranscript.length > 50 ? 50 : _originalTranscript.length)}..., _fullTranscript=${_fullTranscript.substring(0, _fullTranscript.length > 50 ? 50 : _fullTranscript.length)}...');
    debugPrint('🔍 Are they different? ${_fullTranscript != _originalTranscript}');
    
    if (speaker == 'patient' && (sourceLang == 'hi' || sourceLang == 'ur')) {
      // المتحدث هو المصاب ويتحدث بالهندي/أوردو → نستخدم النص المحول (Devanagari)
      // التحقق من أن النص محول (يحتوي على Devanagari)
      final devanagariPattern = RegExp(r'[\u0900-\u097F]');
      if (devanagariPattern.hasMatch(_fullTranscript)) {
        displayText = _fullTranscript; // النص محول إلى Devanagari
        debugPrint('📝 Display: Using converted Hindi (Devanagari) text for patient');
      } else {
        // النص لم يُحول بعد، نستخدم الأصلي
        displayText = _originalTranscript.isNotEmpty ? _originalTranscript : _fullTranscript;
        debugPrint('⚠️ Display: Conversion may have failed, using original text');
      }
    } else {
      // المتحدث هو المسعف أو يتحدث بلغة أخرى → نستخدم النص الأصلي
      displayText = _originalTranscript.isNotEmpty ? _originalTranscript : _fullTranscript;
      debugPrint('📝 Display: Using original text for paramedic or other language');
    }
    
    onTranscript(
      TranscriptEntry(
        speaker: speaker,
        text: displayText,
        translated: _currentTranslation,
        sourceLanguage: sourceLang,
        targetLanguage: targetLang,
      ),
    );
    
    debugPrint('💬 Added to conversation: $speaker ($sourceLang) → $targetLang');

    // مسح النصوص الحالية للجملة التالية
    _fullTranscript = "";
    _originalTranscript = "";
    _currentTranslation = "";
    _lastDetectedLang = '';
    _lastTargetLang = '';
  }

  // --------------------------------------------------------------------------
  // START ALL STREAMS
  // --------------------------------------------------------------------------
  Future<void> start() async {
    if (_isActive || _isConnecting) return;
    
    // التحقق من API key مباشرة بدون await (لأنه محفوظ مسبقاً)
    if (_cachedApiKey == null || _cachedApiKey!.isEmpty) {
      throw Exception('مفتاح OpenAI API مطلوب للاتصال المباشر');
    }

    _isConnecting = true;

    try {
      await _startTranslationStream();
      await Future.delayed(const Duration(milliseconds: 500));
      await _startTranscriptionStream();
      await Future.delayed(const Duration(milliseconds: 500));
      await _startMicrophone();

      _isActive = true;
      debugPrint('✅ All streams started');
    } catch (e) {
      debugPrint('❌ Error starting streams: $e');
      await stop();
      rethrow;
    } finally {
      _isConnecting = false;
    }
  }

  // --------------------------------------------------------------------------
  // STOP EVERYTHING
  // --------------------------------------------------------------------------
  Future<void> stop() async {
    _isActive = false;
    _isConnecting = false;

    // Stop the chunk reading timer
    _audioChunkTimer?.cancel();
    _audioChunkTimer = null;

    try {
      if (_recorder != null) {
        await _recorder!.stopRecorder();
        await _recorder!.closeRecorder();
        _recorder = null;
      }
    } catch (e) {
      debugPrint('❌ Error stopping recorder: $e');
    }

    // Clean up temporary file
    try {
      if (_tempAudioFile != null && await _tempAudioFile!.exists()) {
        await _tempAudioFile!.delete();
      }
      _tempAudioFile = null;
      _lastReadPosition = 0;
    } catch (e) {
      debugPrint('❌ Error cleaning up temp file: $e');
    }

    try {
      await _audioStreamSubscription?.cancel();
      _audioStreamSubscription = null;
    } catch (_) {}

    try {
      await _transcribeChannel?.sink.close();
      _transcribeChannel = null;
    } catch (_) {}

    try {
      await _translateChannel?.sink.close();
      _translateChannel = null;
    } catch (_) {}

    // Reset state
    _fullTranscript = "";
    _currentTranslation = "";
    _lastDetectedLang = '';
    _lastTargetLang = '';

    debugPrint('🛑 All streams stopped');
  }

  // للحفاظ على التوافق مع الكود القديم (لا يُستخدم الآن)
  Future<void> flushRecording(String base64Audio) async {
    // هذه الطريقة لم تعد مستخدمة مع OpenAI Realtime API
    // الصوت يُرسل مباشرة عبر startStream
    debugPrint('⚠️ flushRecording is deprecated with OpenAI Realtime API');
  }
}
