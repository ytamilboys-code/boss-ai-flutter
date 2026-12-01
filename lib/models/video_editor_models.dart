class VideoStageSpec {
  final int stageNumber;
  final String title;
  final String subtitle;
  final List<String> tools;

  const VideoStageSpec({
    required this.stageNumber,
    required this.title,
    required this.subtitle,
    required this.tools,
  });
}

const kVideoEditorStages = <VideoStageSpec>[
  VideoStageSpec(
    stageNumber: 1,
    title: 'Bring in footage',
    subtitle: 'Read raw clip or pull reference reels to study.',
    tools: ['FFmpeg', 'yt-dlp'],
  ),
  VideoStageSpec(
    stageNumber: 2,
    title: 'Clean the voice',
    subtitle: 'Lift speech out of noise, echo, or background music.',
    tools: ['ClearerVoice-Studio', 'resemble-enhance', 'Demucs'],
  ),
  VideoStageSpec(
    stageNumber: 3,
    title: 'Transcribe',
    subtitle: 'Word-by-word timings driving every later cut & caption.',
    tools: ['faster-whisper (free)', 'mlx-whisper', 'ElevenLabs Scribe'],
  ),
  VideoStageSpec(
    stageNumber: 4,
    title: 'Cut',
    subtitle: 'Remove fillers, pauses (>0.4s), and retakes from transcript.',
    tools: ['video-use', 'cut-video', 'clipify'],
  ),
  VideoStageSpec(
    stageNumber: 5,
    title: 'Find B-roll',
    subtitle: 'Stock photos & clips matched to each spoken line.',
    tools: ['stock-media-skill', 'Pexels API', 'Pixabay API'],
  ),
  VideoStageSpec(
    stageNumber: 6,
    title: 'Motion graphics & captions',
    subtitle: 'Word-by-word captions & motion graphics written as code.',
    tools: ['Remotion', 'HyperFrames', 'GSAP', 'three.js', 'Manim'],
  ),
  VideoStageSpec(
    stageNumber: 7,
    title: 'Sound',
    subtitle: 'Music ducking under voice, SFX cues, and final loudness.',
    tools: ['Pedalboard', 'earshot', 'Openverse'],
  ),
  VideoStageSpec(
    stageNumber: 8,
    title: 'Render & check',
    subtitle: 'Export final reel, verify size, loudness (-14 LUFS) & pacing.',
    tools: ['FFmpeg', 'FlashVSR (upscale)'],
  ),
];

class TranscriptCutAnalysis {
  final String cleanedTranscript;
  final List<String> detectedFillers;
  final int pauseMarkersRemoved;
  final List<String> captionChunks;

  const TranscriptCutAnalysis({
    required this.cleanedTranscript,
    required this.detectedFillers,
    required this.pauseMarkersRemoved,
    required this.captionChunks,
  });
}

class StockMediaMatch {
  final String line;
  final String query;
  final String source;
  final String previewUrl;

  const StockMediaMatch({
    required this.line,
    required this.query,
    required this.source,
    this.previewUrl = '',
  });
}

class VideoProjectState {
  String clipPathOrName;
  String referenceReelUrl;
  String voiceCleanerTool;
  double denoiseStrength;
  String transcriberTool;
  String transcriptText;
  double pauseThresholdSec;
  bool removeFillers;
  String aspectRatio; // '9:16' or '16:9'
  String resolution; // '1080p' or '4K'
  int wordsPerCaption;
  bool captionsBelowNeck;
  String motionEngine;
  double musicDuckingDb;
  double targetLufs;
  bool upscaleFlashVsr;
  Set<int> completedStages;

  VideoProjectState({
    this.clipPathOrName = 'raw_talking_head.mp4',
    this.referenceReelUrl = '',
    this.voiceCleanerTool = 'ClearerVoice-Studio',
    this.denoiseStrength = 0.75,
    this.transcriberTool = 'faster-whisper (free)',
    this.transcriptText =
        'Um today I want to show you [pause 0.7s] how to build your own Jarvis AI video pipeline uh in just eight simple stages.',
    this.pauseThresholdSec = 0.4,
    this.removeFillers = true,
    this.aspectRatio = '9:16',
    this.resolution = '1080p',
    this.wordsPerCaption = 2,
    this.captionsBelowNeck = true,
    this.motionEngine = 'Remotion',
    this.musicDuckingDb = -18.0,
    this.targetLufs = -14.0,
    this.upscaleFlashVsr = false,
    Set<int>? completedStages,
  }) : completedStages = completedStages ?? {1};
}
