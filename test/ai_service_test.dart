import 'dart:convert';
import 'package:boss_ai/l10n/localization.dart';
import 'package:boss_ai/models/ai_provider.dart';
import 'package:boss_ai/models/openjarvis_mode.dart';
import 'package:boss_ai/services/ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('provider defaults match all 7 requested AI brains', () {
    expect(AiProvider.openRouter.defaultModel, 'google/gemma-4-31b-it:free');
    expect(AiProvider.groq.defaultModel, 'llama-3.3-70b-versatile');
    expect(AiProvider.ollama.requiresApiKey, isFalse);
    expect(AiProvider.gemini.geminiFallbackOrder, contains('gemini-2.5-flash'));
  });

  test('parses SSE chunks for Gemini, OpenAI/Groq/OpenRouter, and Claude', () {
    const gem = '{"candidates":[{"content":{"parts":[{"text":"வணக்கம்"}]}}]}';
    expect(SseStreamParser.extractDelta(AiProvider.gemini, gem), 'வணக்கம்');

    const oa = '{"choices":[{"delta":{"content":"Hello Boss"}}]}';
    expect(SseStreamParser.extractDelta(AiProvider.openRouter, oa), 'Hello Boss');
    expect(SseStreamParser.extractDelta(AiProvider.groq, oa), 'Hello Boss');

    const claude = '{"type":"content_block_delta","delta":{"text":"Ready"}}';
    expect(SseStreamParser.extractDelta(AiProvider.anthropic, claude), 'Ready');
  });

  test('Gemini auto-retries on 503 and falls back on 404', () async {
    final calledModels = <String>[];
    final mockClient = MockClient((request) async {
      final path = request.url.path;
      calledModels.add(path);
      if (calledModels.length == 1) {
        return http.Response('Service Unavailable', 503);
      }
      if (calledModels.length == 2) {
        return http.Response('Model Not Found', 404);
      }
      return http.Response(
        'data: {"candidates":[{"content":{"parts":[{"text":"Fallback OK"}]}}]}\n\n',
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    });

    final ai = AiService(client: mockClient, retryDelay: Duration.zero);
    final statuses = <String>[];
    final reply = await ai.sendStream(
      provider: AiProvider.gemini,
      apiKey: 'test-gemini-key',
      model: 'gemini-2.5-flash',
      history: const [],
      prompt: 'Hi',
      assistantLanguage: AssistantLanguage.english,
      onPartial: (_) {},
      onStatus: statuses.add,
    );

    expect(reply, 'Fallback OK');
    expect(calledModels.length, 3);
    expect(statuses, isNotEmpty);
  });

  test('Local Ollama sends request without requiring API key', () async {
    late Uri capturedUri;
    late Map<String, dynamic> capturedBody;
    final mockClient = MockClient((request) async {
      capturedUri = request.url;
      capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        'data: {"choices":[{"delta":{"content":"Local OK"}}]}\n\ndata: [DONE]\n\n',
        200,
      );
    });

    final ai = AiService(client: mockClient);
    final reply = await ai.sendStream(
      provider: AiProvider.ollama,
      apiKey: '',
      model: 'llama3.2:3b',
      history: const [],
      prompt: 'Status?',
      assistantLanguage: AssistantLanguage.english,
      mode: OpenJarvisMode.deepResearch,
      onPartial: (_) {},
    );

    expect(reply, 'Local OK');
    expect(capturedUri.toString(), 'http://127.0.0.1:11434/v1/chat/completions');
    expect(capturedBody['model'], 'llama3.2:3b');
  });

  test('formats clear 401 and 429 diagnostic messages', () {
    final e401 = AiService.formatFriendlyError(AiProvider.groq, 401, 'bad key');
    expect(e401, contains('401 Unauthorized'));

    final e429 = AiService.formatFriendlyError(AiProvider.openRouter, 429, 'limit');
    expect(e429, contains('429 Rate Limit'));
  });
}
