import 'dart:io';
import 'package:boss_ai/models/openjarvis_mode.dart';
import 'package:boss_ai/models/video_editor_models.dart';
import 'package:boss_ai/services/memory_skill_service.dart';
import 'package:boss_ai/services/video_editor_service.dart';
import 'package:boss_ai/services/voice_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('MemorySkillService persists memory.json, learns facts, and discovers skills', () async {
    final tempDir = await Directory.systemTemp.createTemp('boss_ai_mem_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    final svc = MemorySkillService(baseDirProvider: () async => tempDir);
    var doc = await svc.learnFromMessage('My name is Kavin and I am working on Jarvis Flutter app');
    expect(doc.userName, 'Kavin');
    expect(doc.facts.any((f) => f.category == 'project'), isTrue);

    final ctx = svc.buildPromptContext(doc);
    expect(ctx, contains('Kavin'));

    // Record 3 deep research traces and run skill discovery + optimization
    for (var i = 0; i < 3; i++) {
      await svc.recordTrace(
        mode: OpenJarvisMode.deepResearch,
        prompt: 'Research AI topic #$i',
        response: 'Report with sources #$i',
      );
    }

    final discovered = await svc.discoverSkills(minTraces: 3);
    expect(
      discovered.any((s) => s.isDiscovered && s.id == 'discovered_deepResearch'),
      isTrue,
    );

    final optimized = await svc.optimizeSkills(minTraces: 3);
    expect(
      optimized.any((s) => s.id == 'discovered_deepResearch' && s.isOptimized),
      isTrue,
    );
  });

  test('VideoEditorService analyzes cuts, generates B-roll cues, SKILL.md, and FFmpeg pipeline', () {
    const transcript =
        'Um today I want to show you [pause 0.7s] how to build an AI video editor uh fast.';
    final analysis = VideoEditorService.analyzeTranscriptCuts(
      transcript,
      removeFillers: true,
      wordsPerCaption: 2,
    );

    expect(analysis.detectedFillers, ['Um', 'uh']);
    expect(analysis.pauseMarkersRemoved, 1);
    expect(analysis.cleanedTranscript, isNot(contains('[pause')));
    expect(analysis.captionChunks.first, 'today I');

    final cues = VideoEditorService.suggestBrollCues(analysis.cleanedTranscript);
    expect(cues, isNotEmpty);

    final project = VideoProjectState(aspectRatio: '9:16', resolution: '1080p');
    final skillMd = VideoEditorService.generateReelSkillMarkdown(project);
    expect(skillMd, contains('name: my-reel-editor'));
    expect(skillMd, contains('9:16'));

    final ffmpeg = VideoEditorService.generateFfmpegPipelineScript(project, analysis);
    expect(ffmpeg, contains('loudnorm=I=-14'));
    expect(ffmpeg, contains('1080:1920'));
  });

  test('VoiceService detects wake word and calls ElevenLabs endpoint', () async {
    expect(VoiceService.containsWakeWord('Jarvis, kal 9 baje reminder'), isTrue);
    expect(VoiceService.containsWakeWord('hello world'), isFalse);
    expect(VoiceService.stripWakeWord('Jarvis, what is the weather?'), 'what is the weather?');

    final mockClient = MockClient((req) async {
      expect(req.url.toString(), 'https://api.elevenlabs.io/v1/text-to-speech/voice123');
      expect(req.headers['xi-api-key'], 'el_secret');
      return http.Response.bytes([1, 2, 3, 4], 200);
    });

    final voice = VoiceService(client: mockClient);
    final bytes = await voice.synthesizeElevenLabs(
      text: 'Jarvis online, boss.',
      apiKey: 'el_secret',
      voiceId: 'voice123',
    );
    expect(bytes, [1, 2, 3, 4]);
  });
}
