import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../models/main_chat_payload.dart';
import '../services/realtime_client.dart';
import '../l10n/app_localizations.dart';
import 'register_case_fields_screen.dart';
// No longer need to import home_screen
import 'history_screen.dart';
import 'settings_screen.dart';

class RegisterCaseRecordingScreen extends StatefulWidget {
  final String? reportCase;
  
  const RegisterCaseRecordingScreen({super.key, this.reportCase});

  @override
  State<RegisterCaseRecordingScreen> createState() => _RegisterCaseRecordingScreenState();
}

class _RegisterCaseRecordingScreenState extends State<RegisterCaseRecordingScreen> {
  final _audioRecorder = AudioRecorder();

  late final RealtimeClient _realtimeClient;

  bool _isStreaming = false;
  bool _isPaused = false;
  bool _isAwaitingResponse = false;
  String? _lastError;

  final List<TranscriptEntry> _transcripts = [];
  final MainChatPayload _formDraft = MainChatPayload();

  Timer? _chunkTimer;
  Duration _recordingDuration = Duration.zero;
  Timer? _durationTimer;
  int _selectedIndex = 0;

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
    _startRecording();
  }

  @override
  void dispose() {
    _chunkTimer?.cancel();
    _durationTimer?.cancel();
    // _audioRecorder.dispose();
    unawaited(_realtimeClient.stop());
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (_isStreaming) return;

    setState(() {
      _isStreaming = true;
      _isPaused = false;
      _isAwaitingResponse = false;
      _lastError = null;
      _transcripts.clear();
      _recordingDuration = Duration.zero;
    });

    try {
      if (!await _audioRecorder.hasPermission()) {
        throw Exception('Microphone permission is required.');
      }

      await _realtimeClient.start();

      await _startNewRecording();
      _chunkTimer = Timer.periodic(
        const Duration(seconds: 6),
        (_) => _flushCurrentRecording(),
      );
      
      // Start duration timer
      _durationTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          setState(() {
            _recordingDuration = Duration(seconds: _recordingDuration.inSeconds + 1);
          });
        },
      );
    } catch (error) {
      setState(() {
        _lastError = 'Unable to start live session.';
        _isStreaming = false;
      });
    }
  }

  Future<void> _startNewRecording() async {
    final tempDirPath = Directory.systemTemp.path;
    final fileName = 'case_${DateTime.now().millisecondsSinceEpoch}.m4a';
    final fullPath = '$tempDirPath/$fileName';
    await _audioRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 16000,
      ),
      path: fullPath,
    );
  }

  Future<void> _flushCurrentRecording({bool finalFlush = false}) async {
    if (!await _audioRecorder.isRecording() || _isPaused) {
      return;
    }
    try {
      setState(() {
        _isAwaitingResponse = true;
      });
      final path = await _audioRecorder.stop();
      if (path != null) {
        final bytes = await File(path).readAsBytes();
        final base64Audio = base64Encode(bytes);
        await _realtimeClient.flushRecording(base64Audio);
      }
      if (!finalFlush && _isStreaming && !_isPaused) {
        await _startNewRecording();
      }
    } catch (_) {
      setState(() {
        _lastError = 'Unable to process live audio chunk.';
      });
    } finally {
      setState(() {
        _isAwaitingResponse = false;
      });
    }
  }

  Future<void> _handlePause() async {
    if (!_isStreaming) return;
    
    setState(() {
      _isPaused = !_isPaused;
    });

    if (_isPaused) {
      _chunkTimer?.cancel();
      if (await _audioRecorder.isRecording()) {
        await _audioRecorder.stop();
      }
    } else {
      await _startNewRecording();
      _chunkTimer = Timer.periodic(
        const Duration(seconds: 6),
        (_) => _flushCurrentRecording(),
      );
    }
  }

  Future<void> _handleStop() async {
    if (!_isStreaming) return;

    _chunkTimer?.cancel();
    _chunkTimer = null;
    _durationTimer?.cancel();
    _durationTimer = null;

    await _flushCurrentRecording(finalFlush: true);
    await _realtimeClient.stop();

    if (!mounted) return;

    // Set report_case in formDraft before navigation
    _formDraft.reportCase = widget.reportCase;
    
    // Navigate to fields screen with data
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RegisterCaseFieldsScreen(
          transcripts: _transcripts,
          formDraft: _formDraft,
        ),
      ),
    );
  }

  Future<void> _handleCancel() async {
    if (!_isStreaming) {
      Navigator.of(context).pop();
      return;
    }

    _chunkTimer?.cancel();
    _chunkTimer = null;
    _durationTimer?.cancel();
    _durationTimer = null;

    await _flushCurrentRecording(finalFlush: true);
    await _realtimeClient.stop();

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
                        _isPaused ? (loc?.paused ?? 'Paused') : (loc?.recording ?? 'Recording...'),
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
                        onPressed: _handleCancel,
                        tooltip: loc?.cancel ?? 'Cancel',
                      ),
                      IconButton(
                        icon: Icon(
                          _isPaused ? Icons.play_arrow : Icons.pause,
                          color: Colors.black87,
                        ),
                        onPressed: _handlePause,
                        tooltip: _isPaused ? (loc?.resume ?? 'Resume') : (loc?.pause ?? 'Pause'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.stop, color: Colors.black87),
                        onPressed: _handleStop,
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
                    child: _buildTranscriptList(),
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
              if (_isAwaitingResponse)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    loc?.processingAudio ?? 'Processing audio...',
                    style: const TextStyle(color: Colors.black87, fontSize: 12),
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


