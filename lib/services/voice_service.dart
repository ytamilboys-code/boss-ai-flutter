import 'dart:convert';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

class VoiceService {
  FlutterTts? _tts;
  AudioPlayer? _audioPlayer;
  final http.Client _client;

  VoiceService({
    FlutterTts? tts,
    AudioPlayer? audioPlayer,
    http.Client? client,
  })  : _tts = tts,
        _audioPlayer = audioPlayer,
        _client = client ?? http.Client();

  FlutterTts get _ttsInstance => _tts ??= FlutterTts();
  AudioPlayer get _audioPlayerInstance => _audioPlayer ??= AudioPlayer();

  static const wakeWords = ['jarvis', 'kettvan', 'ஜார்விஸ்', 'கெட்டவன்'];

  static bool containsWakeWord(String transcript) {
    final lower = transcript.trim().toLowerCase();
    if (lower.isEmpty) return false;
    return wakeWords.any(lower.contains);
  }

  static String stripWakeWord(String transcript) {
    var out = transcript.trim();
    for (final w in wakeWords) {
      out = out.replaceFirst(
        RegExp('^$w[,:\\s-]*', caseSensitive: false),
        '',
      );
    }
    return out.trim();
  }

  void configureHandlers({
    required void Function() onStart,
    required void Function() onComplete,
  }) {
    final tts = _ttsInstance;
    tts.setStartHandler(onStart);
    tts.setCompletionHandler(onComplete);
    tts.setCancelHandler(onComplete);
    tts.setErrorHandler((_) => onComplete());

    _audioPlayerInstance.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.playing) {
        onStart();
      } else if (state == PlayerState.completed || state == PlayerState.stopped) {
        onComplete();
      }
    });
  }

  Future<void> stop() async {
    await _tts?.stop();
    await _audioPlayer?.stop();
  }

  /// Fetches ElevenLabs TTS MP3 bytes; throws descriptive error on 401/429/404.
  Future<Uint8List> synthesizeElevenLabs({
    required String text,
    required String apiKey,
    required String voiceId,
  }) async {
    final cleanKey = apiKey.trim();
    final cleanVoice = voiceId.trim();
    if (cleanKey.isEmpty || cleanVoice.isEmpty) {
      throw Exception('ElevenLabs API Key and Voice ID are required.');
    }

    final uri = Uri.parse(
      'https://api.elevenlabs.io/v1/text-to-speech/$cleanVoice',
    );
    final resp = await _client
        .post(
          uri,
          headers: {
            'xi-api-key': cleanKey,
            'Content-Type': 'application/json',
            'Accept': 'audio/mpeg',
          },
          body: jsonEncode({
            'text': text,
            'model_id': 'eleven_multilingual_v2',
            'voice_settings': {
              'stability': 0.55,
              'similarity_boost': 0.78,
            },
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (resp.statusCode >= 400) {
      throw Exception('ElevenLabs TTS error (${resp.statusCode})');
    }
    return resp.bodyBytes;
  }

  /// Speaks via ElevenLabs if enabled & configured, otherwise falls back to FlutterTts.
  Future<String> speak({
    required String text,
    required double speed,
    required double pitch,
    bool useElevenLabs = false,
    String elevenLabsApiKey = '',
    String elevenLabsVoiceId = '',
  }) async {
    final clean = text.replaceAll(RegExp(r'[*_`#]+'), ' ').trim();
    if (clean.isEmpty) return 'empty';

    if (useElevenLabs &&
        elevenLabsApiKey.trim().isNotEmpty &&
        elevenLabsVoiceId.trim().isNotEmpty) {
      try {
        final audioBytes = await synthesizeElevenLabs(
          text: clean.length > 600 ? clean.substring(0, 600) : clean,
          apiKey: elevenLabsApiKey,
          voiceId: elevenLabsVoiceId,
        );
        await _audioPlayerInstance.stop();
        await _audioPlayerInstance.play(BytesSource(audioBytes));
        return 'elevenlabs';
      } catch (_) {
        // Fall back smoothly to local Android TTS when offline or credits exhausted.
      }
    }

    final tts = _ttsInstance;
    final hasTamil = RegExp(r'[\u0B80-\u0BFF]').hasMatch(clean);
    await tts.setLanguage(hasTamil ? 'ta-IN' : 'en-IN');
    await tts.setSpeechRate((speed * 0.5).clamp(0.2, 1.0));
    await tts.setPitch(pitch.clamp(0.5, 1.6));
    await tts.speak(clean);
    return 'flutter_tts';
  }
}
