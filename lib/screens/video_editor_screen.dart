import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/memory_skill_models.dart';
import '../models/video_editor_models.dart';
import '../services/memory_skill_service.dart';
import '../services/secret_store.dart';
import '../services/video_editor_service.dart';
import '../theme/boss_theme.dart';
import '../widgets/antigem_surface.dart';

class VideoEditorScreen extends StatefulWidget {
  final MemorySkillService memorySkillService;
  final void Function(String prompt) onAskAiInChat;
  final bool embedded;
  final VoidCallback? onSwitchToChat;

  const VideoEditorScreen({
    super.key,
    required this.memorySkillService,
    required this.onAskAiInChat,
    this.embedded = false,
    this.onSwitchToChat,
  });

  @override
  State<VideoEditorScreen> createState() => _VideoEditorScreenState();
}

class _VideoEditorScreenState extends State<VideoEditorScreen> {
  final _picker = ImagePicker();
  final _store = SecretStore();
  final _project = VideoProjectState();
  int _activeStage = 1;

  late final _clipCtrl = TextEditingController(text: _project.clipPathOrName);
  late final _refUrlCtrl = TextEditingController(text: _project.referenceReelUrl);
  late final _transcriptCtrl = TextEditingController(text: _project.transcriptText);
  List<StockMediaMatch> _brollResults = [];
  bool _searchingBroll = false;
  String? _brollError;

  @override
  void dispose() {
    _clipCtrl.dispose();
    _refUrlCtrl.dispose();
    _transcriptCtrl.dispose();
    super.dispose();
  }

  TranscriptCutAnalysis get _analysis => VideoEditorService.analyzeTranscriptCuts(
        _transcriptCtrl.text,
        removeFillers: _project.removeFillers,
        wordsPerCaption: _project.wordsPerCaption,
      );

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      _project.clipPathOrName = file.name;
      _clipCtrl.text = file.name;
      _project.completedStages.add(1);
    });
  }

  Future<void> _runBrollSearch() async {
    final cues = VideoEditorService.suggestBrollCues(_analysis.cleanedTranscript);
    final pexelsKey = await _store.read('pexels_api_key') ?? '';
    if (pexelsKey.trim().isEmpty) {
      setState(() {
        _brollResults = cues;
        _brollError = null;
        _project.completedStages.add(5);
      });
      return;
    }

    setState(() {
      _searchingBroll = true;
      _brollError = null;
    });
    try {
      final query = cues.isNotEmpty ? cues.first.query : 'cinematic technology';
      final live = await VideoEditorService.searchPexels(
        query: query,
        apiKey: pexelsKey,
      );
      if (!mounted) return;
      setState(() {
        _searchingBroll = false;
        _brollResults = [...cues, ...live];
        _project.completedStages.add(5);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searchingBroll = false;
        _brollResults = cues;
        _brollError = e.toString();
      });
    }
  }

  Future<void> _saveAsSkill() async {
    final md = VideoEditorService.generateReelSkillMarkdown(_project);
    final skill = JarvisSkill(
      id: 'custom_reel_studio_${DateTime.now().millisecondsSinceEpoch}',
      name: 'my-reel-editor-${_project.aspectRatio.replaceAll(':', 'x')}',
      description:
          'Custom 8-stage ${_project.aspectRatio} (${_project.resolution}) video workflow.',
      steps: [
        'Clean voice with ${_project.voiceCleanerTool}.',
        'Transcribe using ${_project.transcriberTool}.',
        'Cut pauses > ${_project.pauseThresholdSec.toStringAsFixed(1)}s.',
        'Render ${_project.wordsPerCaption}-word captions via ${_project.motionEngine}.',
        'Normalize loudness to ${_project.targetLufs.toStringAsFixed(0)} LUFS.',
      ],
      neverRules: const [
        'Cover the face with captions.',
        'Clip audio above -1.5 dBTP.',
      ],
      overlayTip: md,
      sourceCatalog: 'video-studio',
    );
    await widget.memorySkillService.installSkill(skill);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved custom editing workflow as a Jarvis Skill!')),
    );
  }

  void _askAiAboutStage(VideoStageSpec stage) {
    final prompt =
        'Help me with Video Editor Stage ${stage.stageNumber} (${stage.title}) using ${stage.tools.join(", ")}. '
        'Current transcript: "${_transcriptCtrl.text}". Aspect: ${_project.aspectRatio}, Resolution: ${_project.resolution}.';
    if (widget.embedded) {
      widget.onSwitchToChat?.call();
    } else {
      Navigator.pop(context);
    }
    widget.onAskAiInChat(prompt);
  }

  @override
  Widget build(BuildContext context) {
    final stage = kVideoEditorStages[_activeStage - 1];
    final analysis = _analysis;

    final content = Column(
      children: [
        if (widget.embedded)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
            child: Row(
              children: [
                const AntiGemStatusDot(color: BossColors.amberGlow, size: 7),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '8-Stage AI Video Studio',
                    style: TextStyle(
                      color: BossColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                AntiGemPill(
                  leading: const Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: BossColors.amberGlow,
                  ),
                  label: 'Ask KETTVAN',
                  active: true,
                  accentColor: BossColors.amberGlow,
                  onTap: () => _askAiAboutStage(stage),
                ),
              ],
            ),
          ),
        SizedBox(
          height: 62,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            itemCount: kVideoEditorStages.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final s = kVideoEditorStages[idx];
              final isSelected = _activeStage == s.stageNumber;
              final isDone = _project.completedStages.contains(s.stageNumber);
              return AntiGemPill(
                active: isSelected,
                accentColor: isSelected
                    ? BossColors.amberGlow
                    : (isDone ? BossColors.blueCore : BossColors.borderCrisp),
                leading: CircleAvatar(
                  radius: 10,
                  backgroundColor: isSelected
                      ? BossColors.amberGlow
                      : (isDone ? BossColors.blueCore : BossColors.steelSlate),
                  child: Text(
                    '${s.stageNumber}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: BossColors.bgDark,
                    ),
                  ),
                ),
                label: s.title,
                maxWidth: 220,
                onTap: () => setState(() => _activeStage = s.stageNumber),
              );
            },
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
            children: [
              AntiGemGlassCard(
                borderColor: BossColors.amberGlow.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STAGE ${stage.stageNumber} OF 8 • ${stage.title.toUpperCase()}',
                      style: const TextStyle(
                        color: BossColors.amberGlow,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stage.subtitle,
                      style: const TextStyle(
                        color: BossColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: stage.tools
                          .map((t) => Chip(label: Text(t, style: const TextStyle(fontSize: 11))))
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AntiGemGlassCard(child: _buildStageBody(analysis)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    onPressed: _activeStage > 1
                        ? () => setState(() => _activeStage--)
                        : null,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Prev'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: BossColors.blueCore,
                      foregroundColor: BossColors.bgDark,
                    ),
                    onPressed: () {
                      setState(() {
                        _project.completedStages.add(_activeStage);
                        if (_activeStage < 8) _activeStage++;
                      });
                    },
                    icon: Icon(_activeStage < 8 ? Icons.arrow_forward : Icons.check),
                    label: Text(_activeStage < 8 ? 'Complete & Next' : 'Mark Done'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      backgroundColor: BossColors.bgCanvas,
      appBar: AppBar(
        title: const Text('8-Stage AI Video Editor Studio'),
        actions: [
          IconButton(
            tooltip: 'Ask KETTVAN AI about this stage',
            icon: const Icon(Icons.auto_awesome, color: BossColors.amberGlow),
            onPressed: () => _askAiAboutStage(stage),
          ),
        ],
      ),
      body: content,
    );
  }

  Widget _buildStageBody(TranscriptCutAnalysis analysis) {
    switch (_activeStage) {
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _clipCtrl,
              onChanged: (v) => _project.clipPathOrName = v,
              decoration: const InputDecoration(
                labelText: 'Raw Video Filename / Path',
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _pickVideo,
              icon: const Icon(Icons.video_library),
              label: const Text('Pick Video from Phone Gallery'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _refUrlCtrl,
              onChanged: (v) => _project.referenceReelUrl = v,
              decoration: const InputDecoration(
                labelText: 'Optional Reference Reel URL (yt-dlp)',
                hintText: 'https://...',
              ),
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Voice Isolation Tool', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ['ClearerVoice-Studio', 'resemble-enhance', 'Demucs']
                  .map((t) => ChoiceChip(
                        label: Text(t),
                        selected: _project.voiceCleanerTool == t,
                        onSelected: (_) => setState(() => _project.voiceCleanerTool = t),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            Text('Denoise / Echo Removal Strength: ${(_project.denoiseStrength * 100).round()}%'),
            Slider(
              value: _project.denoiseStrength,
              min: 0.1,
              max: 1.0,
              onChanged: (v) => setState(() => _project.denoiseStrength = v),
            ),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ['faster-whisper (free)', 'mlx-whisper (Mac)', 'ElevenLabs Scribe']
                  .map((t) => ChoiceChip(
                        label: Text(t),
                        selected: _project.transcriberTool == t,
                        onSelected: (_) => setState(() => _project.transcriberTool = t),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _transcriptCtrl,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Word-level Transcript (include [pause 0.7s] or fillers to test cuts)',
              ),
            ),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Remove Filler Words (um, uh, like, basically)'),
              value: _project.removeFillers,
              onChanged: (v) => setState(() => _project.removeFillers = v),
            ),
            Text('Cut Pauses Longer Than: ${_project.pauseThresholdSec.toStringAsFixed(1)} s'),
            Slider(
              value: _project.pauseThresholdSec,
              min: 0.2,
              max: 1.5,
              divisions: 13,
              onChanged: (v) => setState(() => _project.pauseThresholdSec = v),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BossColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BossColors.borderCrisp, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cut Analysis: ${analysis.detectedFillers.length} fillers • ${analysis.pauseMarkersRemoved} pauses removed',
                    style: const TextStyle(
                      color: BossColors.amberGlow,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    analysis.cleanedTranscript.isEmpty
                        ? '(Empty transcript)'
                        : analysis.cleanedTranscript,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        );
      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FilledButton.icon(
              onPressed: _searchingBroll ? null : _runBrollSearch,
              icon: const Icon(Icons.search),
              label: Text(
                _searchingBroll
                    ? 'Searching...'
                    : 'Match B-Roll Cues (stock-media-skill / Pexels)',
              ),
            ),
            if (_brollError != null) ...[
              const SizedBox(height: 8),
              Text(
                _brollError!,
                style: const TextStyle(color: BossColors.errorCoral, fontSize: 12),
              ),
            ],
            const SizedBox(height: 10),
            if (_brollResults.isEmpty)
              const Text(
                'Tap Match B-Roll Cues to extract visual stock queries from your transcript.',
                style: TextStyle(color: BossColors.textMuted),
              )
            else
              ..._brollResults.map(
                (m) => AntiGemGlassCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  surfaceColor: BossColors.surfaceElevated,
                  borderRadius: 12,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.movie_filter, color: BossColors.blueCore),
                    title: Text('Query: ${m.query}'),
                    subtitle: Text('${m.source} • ${m.line}'),
                  ),
                ),
              ),
          ],
        );
      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Aspect & Resolution', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: ['9:16', '16:9']
                  .map((r) => ChoiceChip(
                        label: Text(r),
                        selected: _project.aspectRatio == r,
                        onSelected: (_) => setState(() => _project.aspectRatio = r),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: ['1080p', '4K']
                  .map((r) => ChoiceChip(
                        label: Text(r),
                        selected: _project.resolution == r,
                        onSelected: (_) => setState(() => _project.resolution = r),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 10),
            const Text('Motion Graphics Engine', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ['Remotion', 'HyperFrames', 'GSAP', 'three.js', 'Manim']
                  .map((e) => ChoiceChip(
                        label: Text(e),
                        selected: _project.motionEngine == e,
                        onSelected: (_) => setState(() => _project.motionEngine = e),
                      ))
                  .toList(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Place Captions Below Neck Safe-Zone'),
              value: _project.captionsBelowNeck,
              onChanged: (v) => setState(() => _project.captionsBelowNeck = v),
            ),
            Text('Words Per Caption Chunk: ${_project.wordsPerCaption}'),
            Slider(
              value: _project.wordsPerCaption.toDouble(),
              min: 1,
              max: 4,
              divisions: 3,
              onChanged: (v) => setState(() => _project.wordsPerCaption = v.round()),
            ),
            const Text('Caption Chunk Preview:', style: TextStyle(color: BossColors.amberGlow)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: analysis.captionChunks.map((c) => Chip(label: Text(c))).toList(),
            ),
          ],
        );
      case 7:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Music Ducking Under Voice: ${_project.musicDuckingDb.toStringAsFixed(0)} dB'),
            Slider(
              value: _project.musicDuckingDb,
              min: -30,
              max: -6,
              divisions: 24,
              onChanged: (v) => setState(() => _project.musicDuckingDb = v),
            ),
            Text('Target Integrated Loudness: ${_project.targetLufs.toStringAsFixed(0)} LUFS'),
            Slider(
              value: _project.targetLufs,
              min: -20,
              max: -9,
              divisions: 11,
              onChanged: (v) => setState(() => _project.targetLufs = v),
            ),
            const Text(
              'Recommended tools: Pedalboard (ducking/EQ), earshot (loudness verification), Openverse (free SFX).',
              style: TextStyle(color: BossColors.textMuted, fontSize: 12),
            ),
          ],
        );
      default:
        final script =
            VideoEditorService.generateFfmpegPipelineScript(_project, analysis);
        final skillMd = VideoEditorService.generateReelSkillMarkdown(_project);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Optional FlashVSR AI Upscale Pass'),
              value: _project.upscaleFlashVsr,
              onChanged: (v) => setState(() => _project.upscaleFlashVsr = v),
            ),
            const Text(
              'Generated FFmpeg Render Pipeline',
              style: TextStyle(color: BossColors.amberGlow, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BossColors.bgCanvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: BossColors.borderCrisp, width: 1),
              ),
              child: SelectableText(
                script,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: script));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('FFmpeg pipeline copied!')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy FFmpeg Pipeline'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: skillMd));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('SKILL.md copied!')),
                    );
                  },
                  icon: const Icon(Icons.description, size: 16),
                  label: const Text('Copy SKILL.md'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: BossColors.amberGlow,
                    foregroundColor: BossColors.bgDark,
                  ),
                  onPressed: _saveAsSkill,
                  icon: const Icon(Icons.save),
                  label: const Text('Save as Jarvis Skill'),
                ),
              ],
            ),
          ],
        );
    }
  }
}
