import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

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

class RealtimeClient {
  RealtimeClient({
    required this.onTranscript,
    required this.onFormUpdate,
    required this.onError,
    String? realtimeUrl,
  }) : _realtimeUrl = realtimeUrl ?? 'ws://mubeen.wowdigital.sa/session';

  final String _realtimeUrl;
  final TranscriptCallback onTranscript;
  final FormUpdateCallback onFormUpdate;
  final ErrorCallback onError;

  WebSocketChannel? _channel;
  final List<VoidCallback> _flushResolvers = <VoidCallback>[];

  Future<void> start() async {
    if (_channel != null) {
      return;
    }
    try {
      _channel = WebSocketChannel.connect(Uri.parse(_realtimeUrl));
    } catch (error) {
      final message =
          error is Error ? error.toString() : 'Unable to start realtime session.';
      onError(message);
      rethrow;
    }

    _channel!.stream.listen(
      (dynamic data) {
        try {
          final parsed = jsonDecode(data as String) as Map<String, dynamic>;
          final type = parsed['type'] as String?;
          final payload = parsed['payload'] as Map<String, dynamic>?;

          if (type == 'transcript' && payload != null) {
            onTranscript(
              TranscriptEntry(
                speaker: payload['speaker']?.toString() ?? 'assistant',
                text: payload['text']?.toString() ?? '',
                translated: payload['translated']?.toString(),
                sourceLanguage: payload['source_language']?.toString(),
                targetLanguage: payload['target_language']?.toString(),
              ),
            );
            _resolveFlushResolvers();
          } else if (type == 'form_state' && payload != null) {
            Map<String, dynamic>? dataMap;
            if (payload['data'] is Map<String, dynamic>) {
              dataMap = payload['data'] as Map<String, dynamic>;
            } else {
              dataMap = <String, dynamic>{};
              payload.forEach((key, value) {
                if (![
                  'type',
                  'text',
                  'speaker',
                  'source_language',
                  'target_language',
                  'translated',
                ].contains(key)) {
                  dataMap![key] = value;
                }
              });
            }
            if (dataMap != null) {
              onFormUpdate(dataMap);
            }
            _resolveFlushResolvers();
          } else if (type == 'error' && payload != null) {
            final message = payload['message']?.toString() ??
                'Unknown error from realtime gateway.';
            onError(message);
            _resolveFlushResolvers();
          }
        } catch (error) {
          onError('Failed to parse realtime message.');
        }
      },
      onError: (Object error) {
        final message =
            error is Error ? error.toString() : 'Realtime socket error.';
        onError(message);
        _resolveFlushResolvers();
      },
      onDone: () {
        _resolveFlushResolvers();
        _channel = null;
      },
    );
  }

  Future<void> stop() async {
    final channel = _channel;
    if (channel == null) {
      return;
    }
    await channel.sink.close();
    _channel = null;
  }

  Future<void> flushRecording(String base64Audio) async {
    final channel = _channel;
    if (channel == null) {
      onError('Realtime session not ready to receive audio.');
      _resolveFlushResolvers();
      return;
    }

    await Future<void>.microtask(() {
      bool settled = false;

      void onResolve() {
        if (settled) return;
        settled = true;
        _flushResolvers.remove(onResolve);
      }

      _flushResolvers.add(onResolve);

      try {
        channel.sink.add(
          jsonEncode({
            'type': 'audio_chunk',
            'payload': {'base64': base64Audio},
          }),
        );
      } catch (error) {
        final message = error is Error
            ? error.toString()
            : 'Failed to send audio chunk upstream.';
        onError(message);
        onResolve();
      }
    });
  }

  void _resolveFlushResolvers() {
    if (_flushResolvers.isEmpty) {
      return;
    }
    final resolvers = List<VoidCallback>.from(_flushResolvers);
    _flushResolvers.clear();
    for (final resolve in resolvers) {
      resolve();
    }
  }
}


