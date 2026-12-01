import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/video_editor_models.dart';

class VideoEditorService {
  static final _fillerWords = RegExp(
    r'\b(um+|uh+|er+|ah+|like|basically|actually|you know|sort of)\b',
    caseSensitive: false,
  );
  static final _pauseMarker = RegExp(r'\[pause[^\]]*\]', caseSensitive: false);

  static TranscriptCutAnalysis analyzeTranscriptCuts(
    String transcript, {
    bool removeFillers = true,
    int wordsPerCaption = 2,
  }) {
    final fillers = <String>[];
    var working = transcript.trim();

    final pauses = _pauseMarker.allMatches(working).length;
    working = working.replaceAll(_pauseMarker, ' ');

    if (removeFillers) {
      for (final m in _fillerWords.allMatches(working)) {
        final w = m.group(0);
        if (w != null && w.isNotEmpty) fillers.add(w);
      }
      working = working.replaceAll(_fillerWords, ' ');
    }

    working = working
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\s+([,.!?])'), r'$1')
        .trim();

    final words = working.isEmpty ? <String>[] : working.split(RegExp(r'\s+'));
    final step = wordsPerCaption < 1 ? 2 : wordsPerCaption;
    final chunks = <String>[];
    for (var i = 0; i < words.length; i += step) {
      final end = (i + step < words.length) ? i + step : words.length;
      chunks.add(words.sublist(i, end).join(' '));
    }

    return TranscriptCutAnalysis(
      cleanedTranscript: working,
      detectedFillers: fillers,
      pauseMarkersRemoved: pauses,
      captionChunks: chunks,
    );
  }

  static List<StockMediaMatch> suggestBrollCues(String cleanedTranscript) {
    final sentences = cleanedTranscript
        .split(RegExp(r'[.!?]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (sentences.isEmpty) return const [];

    const stopWords = {
      'the',
      'a',
      'an',
      'is',
      'are',
      'to',
      'of',
      'in',
      'and',
      'for',
      'with',
      'how',
      'just',
      'your',
      'own',
      'this',
      'that',
      'want',
      'show',
      'you',
      'today',
    };

    return sentences.map((line) {
      final keywords = line
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
          .split(RegExp(r'\s+'))
          .where((w) => w.length > 2 && !stopWords.contains(w))
          .take(3)
          .join(' ');
      final query = keywords.isEmpty ? 'cinematic tech workspace' : keywords;
      return StockMediaMatch(
        line: line,
        query: query,
        source: 'stock-media-skill',
      );
    }).toList();
  }

  static Future<List<StockMediaMatch>> searchPexels({
    required String query,
    required String apiKey,
    http.Client? client,
  }) async {
    final c = client ?? http.Client();
    final uri = Uri.parse(
      'https://api.pexels.com/videos/search?query=${Uri.encodeComponent(query)}&per_page=4',
    );
    final resp = await c
        .get(uri, headers: {'Authorization': apiKey.trim()})
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode >= 400) {
      throw Exception('Pexels API error (${resp.statusCode})');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final videos = (data['videos'] as List?) ?? const [];
    return videos.map((v) {
      final map = v as Map<String, dynamic>;
      return StockMediaMatch(
        line: 'Pexels clip #${map['id']} (${map['duration']}s)',
        query: query,
        source: 'Pexels',
        previewUrl: (map['url'] ?? '').toString(),
      );
    }).toList();
  }

  static String generateReelSkillMarkdown(VideoProjectState project) {
    return '''---
name: my-reel-editor
description: Edit my talking-head videos into ${project.aspectRatio} reels. Use when I say "edit this reel".
---

# My Reel Editor (${project.resolution})

## Before editing
- Target aspect: ${project.aspectRatio} (${project.resolution})
- Voice cleaner: ${project.voiceCleanerTool}
- Transcriber: ${project.transcriberTool}
- Motion graphics engine: ${project.motionEngine}

## Steps
1. Bring in footage: `${project.clipPathOrName}` via FFmpeg.
2. Clean the voice using ${project.voiceCleanerTool} (strength ${(project.denoiseStrength * 100).round()}%).
3. Transcribe word-by-word timings with ${project.transcriberTool}.
4. Cut fillers (${project.removeFillers ? 'enabled' : 'disabled'}) and pauses over ${project.pauseThresholdSec.toStringAsFixed(1)} s.
5. Insert B-roll matched to key spoken lines (Pexels / Pixabay).
6. Render ${project.wordsPerCaption}-word captions ${project.captionsBelowNeck ? 'below the neck' : 'centered'} using ${project.motionEngine}.
7. Mix audio with music ducking at ${project.musicDuckingDb.toStringAsFixed(0)} dB and normalize to ${project.targetLufs.toStringAsFixed(0)} LUFS.
8. Render final output${project.upscaleFlashVsr ? ' + FlashVSR upscale' : ''} and verify size & pacing.

## Never
- Cover the speaker face with caption text.
- Alter original skin-tone colour grading unexpectedly.
''';
  }

  static String generateFfmpegPipelineScript(
    VideoProjectState project,
    TranscriptCutAnalysis analysis,
  ) {
    final scaleFilter = project.aspectRatio == '9:16'
        ? (project.resolution == '4K' ? '2160:3840' : '1080:1920')
        : (project.resolution == '4K' ? '3840:2160' : '1920:1080');
    final inputName = project.clipPathOrName.trim().isEmpty
        ? 'input.mp4'
        : project.clipPathOrName.trim();

    return '''# BOSS AI • 8-Stage AI Video Pipeline
# Stage 1: Bring in footage
${project.referenceReelUrl.trim().isNotEmpty ? 'yt-dlp -f "bv*+ba/b" "${project.referenceReelUrl.trim()}" -o reference_reel.mp4' : '# Using local clip: $inputName'}
ffmpeg -i "$inputName" -vn -acodec pcm_s16le -ar 44100 stage1_voice.wav

# Stage 2: Clean the voice (${project.voiceCleanerTool})
# Recommended: demucs --two-stems=vocals stage1_voice.wav

# Stage 3 & 4: Transcribe (${project.transcriberTool}) & Cut (${analysis.detectedFillers.length} fillers, ${analysis.pauseMarkersRemoved} pauses flagged)
ffmpeg -i "$inputName" -af "silenceremove=stop_periods=-1:stop_duration=${project.pauseThresholdSec.toStringAsFixed(1)}:stop_threshold=-35dB" stage4_tight.mp4

# Stage 5 & 6: B-Roll + Motion Captions (${project.motionEngine}, ${project.wordsPerCaption} words/chunk, ${analysis.captionChunks.length} chunks)
# Render captions.srt / Remotion overlay onto $scaleFilter canvas

# Stage 7 & 8: Sound (${project.targetLufs.toStringAsFixed(0)} LUFS, duck ${project.musicDuckingDb.toStringAsFixed(0)} dB) & Final Render
ffmpeg -i stage4_tight.mp4 -vf "scale=$scaleFilter:force_original_aspect_ratio=decrease,pad=$scaleFilter:(ow-iw)/2:(oh-ih)/2" -af "loudnorm=I=${project.targetLufs.toStringAsFixed(0)}:TP=-1.5:LRA=11" -c:v libx264 -preset medium -crf 18 -c:a aac -b:a 192k final_reel_${project.resolution}.mp4
${project.upscaleFlashVsr ? '# Optional FlashVSR upscale pass on final_reel_${project.resolution}.mp4' : ''}''';
  }
}
