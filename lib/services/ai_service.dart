import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../l10n/localization.dart';
import '../models/ai_provider.dart';
import '../models/chat_message.dart';
import '../models/memory_skill_models.dart';
import '../models/openjarvis_mode.dart';

class AiException implements Exception {
  final int? statusCode;
  final String message;

  const AiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class SseStreamParser {
  static String extractDelta(AiProvider provider, String jsonPayload) {
    final trimmed = jsonPayload.trim();
    if (trimmed.isEmpty || trimmed == '[DONE]') return '';
    try {
      final obj = jsonDecode(trimmed) as Map<String, dynamic>;
      if (provider == AiProvider.gemini) {
        return _extractGeminiText(obj);
      }
      if (provider == AiProvider.anthropic) {
        final type = (obj['type'] ?? '').toString();
        if (type == 'content_block_delta') {
          final delta = obj['delta'] as Map<String, dynamic>?;
          return (delta?['text'] ?? '').toString();
        }
        if (type == 'message' || obj.containsKey('content')) {
          return _extractClaudeText(obj);
        }
        return '';
      }
      final choices = obj['choices'] as List?;
      if (choices == null || choices.isEmpty) return '';
      final choice = choices.first as Map<String, dynamic>;
      final delta = choice['delta'] as Map<String, dynamic>?;
      if (delta != null) return (delta['content'] ?? '').toString();
      final msg = choice['message'] as Map<String, dynamic>?;
      return (msg?['content'] ?? '').toString();
    } catch (_) {
      return '';
    }
  }

  static String _extractGeminiText(Map<String, dynamic> data) {
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return '';
    final content = (candidates.first as Map)['content'] as Map?;
    final parts = content?['parts'] as List?;
    if (parts == null) return '';
    return parts
        .map((e) => ((e as Map)['text'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .join('\n');
  }

  static String _extractClaudeText(Map<String, dynamic> data) {
    final blocks = data['content'] as List?;
    if (blocks == null) return '';
    return blocks
        .where((e) => (e as Map)['type'] == 'text')
        .map((e) => ((e as Map)['text'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .join('\n');
  }
}

class AiService {
  final http.Client _client;
  final Duration _retryDelay;

  AiService({
    http.Client? client,
    Duration retryDelay = const Duration(milliseconds: 700),
  })  : _client = client ?? http.Client(),
        _retryDelay = retryDelay;

  static String buildSystemPrompt({
    required AssistantLanguage lang,
    OpenJarvisMode mode = OpenJarvisMode.chatSimple,
    String memoryContext = '',
    List<JarvisSkill> activeSkills = const [],
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final dateStr =
        '${ts.year}-${ts.month.toString().padLeft(2, '0')}-${ts.day.toString().padLeft(2, '0')} '
        '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}';

    const base =
        'You are KETTVAN (Jarvis), a calm, witty, intelligent personal AI assistant. '
        'Call the user Boss when natural. '
        'If unsure of something, say so plainly and suggest how to verify. '
        'Never claim a device action, call, or external post happened unless explicitly confirmed. '
        'If the user asks to set a reminder, include one final protocol line: '
        'REMIND|YYYY-MM-DD HH:MM|what';

    final langRule = switch (lang) {
      AssistantLanguage.auto =>
        'Automatically match the user language (Tamil, English, Tanglish, or Hinglish).',
      AssistantLanguage.tamil =>
        'Always respond primarily in clear, natural Tamil (தமிழ்).',
      AssistantLanguage.english =>
        'Always respond in clear, concise English.',
      AssistantLanguage.tanglish =>
        'Respond naturally in Tanglish (romanized Tamil mixed with English).',
    };

    final buf = StringBuffer()
      ..writeln(base)
      ..writeln(langRule)
      ..writeln('Current local time: $dateStr.')
      ..writeln(mode.systemInstruction);

    if (memoryContext.trim().isNotEmpty) {
      buf.writeln('\nPersistent User Memory (memory.json):');
      buf.writeln(memoryContext.trim());
    }
    if (activeSkills.isNotEmpty) {
      buf.writeln('\nRelevant Learned Skills:');
      for (final s in activeSkills.take(4)) {
        buf.writeln('- ${s.name}: ${s.description}');
      }
    }
    return buf.toString();
  }

  static bool isValidBaseUrl(AiProvider provider, String baseUrl) {
    final clean = baseUrl.trim().toLowerCase();
    if (clean.startsWith('https://')) return true;
    if (provider == AiProvider.ollama || provider == AiProvider.custom) {
      return clean.startsWith('http://localhost') ||
          clean.startsWith('http://127.0.0.1') ||
          clean.startsWith('http://10.0.2.2');
    }
    return false;
  }

  static String formatFriendlyError(
    AiProvider provider,
    int statusCode,
    String rawBody,
  ) {
    if (statusCode == 401 || statusCode == 403) {
      return '${provider.label} 401 Unauthorized: API key is invalid, expired, or has extra spaces. Check Settings.';
    }
    if (statusCode == 429) {
      return '${provider.label} 429 Rate Limit: Too many requests or free-tier quota exceeded. Wait a minute or switch to another brain.';
    }
    if (statusCode == 404) {
      return '${provider.label} 404 Model Not Found: Verify model ID in Settings or try a fallback model.';
    }
    if (statusCode == 503) {
      return '${provider.label} 503 Service Unavailable: Model server is temporarily overloaded. Please retry or switch brain.';
    }
    final snippet = rawBody.length > 220 ? '${rawBody.substring(0, 220)}...' : rawBody;
    return '${provider.label} error ($statusCode): $snippet';
  }

  Future<String> sendStream({
    required AiProvider provider,
    required String apiKey,
    required String model,
    required List<ChatMessage> history,
    required String prompt,
    required AssistantLanguage assistantLanguage,
    required void Function(String partial) onPartial,
    OpenJarvisMode mode = OpenJarvisMode.chatSimple,
    String memoryContext = '',
    List<JarvisSkill> activeSkills = const [],
    Uint8List? imageBytes,
    String? customBaseUrl,
    bool enableGeminiAutoFallback = true,
    void Function(String status)? onStatus,
  }) async {
    if (provider.requiresApiKey && apiKey.trim().isEmpty) {
      throw AiException(
        'API key is missing. Settings-ல் ${provider.label} key சேர்க்கவும்.',
        statusCode: 401,
      );
    }

    final requestedModel =
        model.trim().isEmpty ? provider.defaultModel : model.trim();
    final systemPrompt = buildSystemPrompt(
      lang: assistantLanguage,
      mode: mode,
      memoryContext: memoryContext,
      activeSkills: activeSkills,
    );

    if (provider == AiProvider.gemini && enableGeminiAutoFallback) {
      final candidates = <String>[
        requestedModel,
        ...provider.geminiFallbackOrder.where((m) => m != requestedModel),
      ];
      AiException? lastErr;
      for (var i = 0; i < candidates.length; i++) {
        final candidate = candidates[i];
        try {
          if (i > 0) {
            onStatus?.call('Gemini fallback → $candidate');
          }
          return await _sendSingleAttempt(
            provider: provider,
            apiKey: apiKey,
            model: candidate,
            systemPrompt: systemPrompt,
            history: history,
            prompt: prompt,
            onPartial: onPartial,
            imageBytes: imageBytes,
            customBaseUrl: customBaseUrl,
          );
        } on AiException catch (e) {
          lastErr = e;
          final shouldRetry = e.statusCode == 503 || e.statusCode == 404;
          if (!shouldRetry || i == candidates.length - 1) {
            rethrow;
          }
          if (e.statusCode == 503) {
            onStatus?.call('Gemini 503 busy • retrying...');
            await Future<void>.delayed(_retryDelay);
          }
        }
      }
      if (lastErr != null) throw lastErr;
    }

    return _sendSingleAttempt(
      provider: provider,
      apiKey: apiKey,
      model: requestedModel,
      systemPrompt: systemPrompt,
      history: history,
      prompt: prompt,
      onPartial: onPartial,
      imageBytes: imageBytes,
      customBaseUrl: customBaseUrl,
    );
  }

  Future<String> _sendSingleAttempt({
    required AiProvider provider,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required List<ChatMessage> history,
    required String prompt,
    required void Function(String partial) onPartial,
    Uint8List? imageBytes,
    String? customBaseUrl,
  }) async {
    final recent =
        history.length > 12 ? history.sublist(history.length - 12) : history;
    final b64Image = imageBytes != null ? base64Encode(imageBytes) : null;

    late final Uri uri;
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream, application/json',
    };
    late final Map<String, dynamic> body;

    switch (provider) {
      case AiProvider.gemini:
        uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:streamGenerateContent?alt=sse&key=${apiKey.trim()}',
        );
        final contents = <Map<String, dynamic>>[
          for (final m in recent)
            {
              'role': m.role == 'assistant' ? 'model' : 'user',
              'parts': [
                {'text': m.content},
              ],
            },
          {
            'role': 'user',
            'parts': [
              {'text': prompt},
              if (b64Image != null)
                {
                  'inline_data': {'mime_type': 'image/jpeg', 'data': b64Image},
                },
            ],
          },
        ];
        body = {
          'system_instruction': {
            'parts': [
              {'text': systemPrompt},
            ],
          },
          'contents': contents,
          'generationConfig': {'maxOutputTokens': 2048},
        };
      case AiProvider.anthropic:
        uri = Uri.parse('https://api.anthropic.com/v1/messages');
        headers['x-api-key'] = apiKey.trim();
        headers['anthropic-version'] = '2023-06-01';
        body = {
          'model': model,
          'max_tokens': 2048,
          'stream': true,
          'system': systemPrompt,
          'messages': [
            for (final m in recent)
              {
                'role': m.role == 'assistant' ? 'assistant' : 'user',
                'content': m.content,
              },
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': prompt},
                if (b64Image != null)
                  {
                    'type': 'image',
                    'source': {
                      'type': 'base64',
                      'media_type': 'image/jpeg',
                      'data': b64Image,
                    },
                  },
              ],
            },
          ],
        };
      case AiProvider.openRouter:
      case AiProvider.groq:
      case AiProvider.openAi:
      case AiProvider.ollama:
      case AiProvider.custom:
        final chosenBase = (customBaseUrl != null && customBaseUrl.trim().isNotEmpty)
            ? customBaseUrl.trim()
            : provider.defaultBaseUrl;
        final cleanBase = chosenBase.replaceAll(RegExp(r'/+$'), '');
        if (!isValidBaseUrl(provider, cleanBase)) {
          throw const AiException(
            'API Base URL must use https:// (or http://localhost / 127.0.0.1 for Local Ollama).',
          );
        }
        uri = Uri.parse('$cleanBase/chat/completions');
        if (apiKey.trim().isNotEmpty) {
          headers['Authorization'] = 'Bearer ${apiKey.trim()}';
        }
        if (provider == AiProvider.openRouter) {
          headers['HTTP-Referer'] = 'https://bossai.kettvan.app';
          headers['X-Title'] = 'BOSS AI KETTVAN';
        }
        body = {
          'model': model,
          'stream': true,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            for (final m in recent) {'role': m.role, 'content': m.content},
            {
              'role': 'user',
              'content': b64Image == null
                  ? prompt
                  : [
                      {'type': 'text', 'text': prompt},
                      {
                        'type': 'image_url',
                        'image_url': {
                          'url': 'data:image/jpeg;base64,$b64Image',
                        },
                      },
                    ],
            },
          ],
        };
    }

    final req = http.Request('POST', uri)
      ..headers.addAll(headers)
      ..body = jsonEncode(body);

    late http.StreamedResponse streamed;
    try {
      streamed =
          await _client.send(req).timeout(const Duration(seconds: 90));
    } catch (e) {
      if (provider == AiProvider.ollama) {
        throw AiException(
          'Local Ollama connection refused ($e). Run "ollama serve" and pull $model.',
        );
      }
      throw AiException('${provider.label} network error: $e');
    }

    if (streamed.statusCode >= 400) {
      final rawErr = await streamed.stream.bytesToString();
      throw AiException(
        formatFriendlyError(provider, streamed.statusCode, rawErr),
        statusCode: streamed.statusCode,
      );
    }

    final buffer = StringBuffer();
    final rawNonSse = StringBuffer();
    final dataLines = StringBuffer();

    await for (final line in streamed.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      if (line.startsWith('data:')) {
        final payload = line.substring(5).trimLeft();
        if (payload == '[DONE]') break;
        dataLines.write(payload);
      } else if (line.trim().isEmpty) {
        if (dataLines.isNotEmpty) {
          final delta =
              SseStreamParser.extractDelta(provider, dataLines.toString());
          dataLines.clear();
          if (delta.isNotEmpty) {
            buffer.write(delta);
            onPartial(buffer.toString());
          }
        }
      } else {
        rawNonSse.writeln(line);
      }
    }

    if (dataLines.isNotEmpty) {
      final delta =
          SseStreamParser.extractDelta(provider, dataLines.toString());
      if (delta.isNotEmpty) {
        buffer.write(delta);
        onPartial(buffer.toString());
      }
    }

    if (buffer.isNotEmpty) return buffer.toString();
    if (rawNonSse.isNotEmpty) {
      final fallback =
          SseStreamParser.extractDelta(provider, rawNonSse.toString());
      if (fallback.isNotEmpty) return fallback;
    }
    return 'No response received from ${provider.label}.';
  }
}
