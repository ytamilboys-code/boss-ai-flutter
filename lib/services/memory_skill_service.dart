import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/memory_skill_models.dart';
import '../models/openjarvis_mode.dart';

class MemorySkillService {
  final Future<Directory> Function() _baseDirProvider;

  MemorySkillService({Future<Directory> Function()? baseDirProvider})
      : _baseDirProvider = baseDirProvider ?? getApplicationDocumentsDirectory;

  static List<JarvisSkill> get catalogSkills => const [
        JarvisSkill(
          id: 'my-reel-editor',
          name: 'my-reel-editor',
          description:
              'Edit talking-head videos into 9:16 reels with below-neck 2-word captions and -14 LUFS loudness.',
          steps: [
            'Transcribe with word timings (faster-whisper or ElevenLabs Scribe).',
            'Cut fillers and pauses over 0.4 s.',
            'Add word-by-word captions below the neck, 2 words at a time.',
            'Duck music under voice (-18 dB), never louder.',
            'Render via FFmpeg and check file size and loudness.',
          ],
          neverRules: [
            'Cover the face with text.',
            'Change the colour of the original footage.',
          ],
          sourceCatalog: 'pdf4:creator-skill',
        ),
        JarvisSkill(
          id: 'video-use',
          name: 'video-use',
          description:
              'Edit any video by conversation: transcribe, cut silences/repeats, add B-roll, subtitle.',
          steps: [
            'Inspect raw footage metadata with FFmpeg.',
            'Clean speech with ClearerVoice-Studio / Demucs.',
            'Generate cut list from transcript and render.',
          ],
          sourceCatalog: 'github.com/browser-use/video-use',
        ),
        JarvisSkill(
          id: 'hermes-arxiv',
          name: 'hermes:arxiv',
          description:
              'Search, summarize, and cite recent AI research papers with structured takeaways.',
          steps: [
            'Query recent papers matching topic keywords.',
            'Extract problem, architecture, benchmarks, and limitations.',
            'Return summary with direct citation links.',
          ],
          sourceCatalog: 'openjarvis:catalog',
        ),
        JarvisSkill(
          id: 'deep-research-cite',
          name: 'deep-research-cite',
          description:
              'Multi-step research over local indexed notes and web references with citations.',
          steps: [
            'Scan indexed notes and user memory for prior context.',
            'Synthesize claims across multiple angles.',
            'Attach source references at the end of every report.',
          ],
          sourceCatalog: 'openjarvis:deep-research',
        ),
      ];

  static List<ScheduledMonitorTask> get defaultMonitors => const [
        ScheduledMonitorTask(
          id: 'mon_morning_brief',
          title: 'Daily 7:00 AM Briefing Digest',
          scheduleLabel: '0 7 * * * (Daily 7 AM)',
          prompt:
              'Generate today\'s concise Morning Briefing covering priorities, pending reminders, and focus blocks.',
        ),
        ScheduledMonitorTask(
          id: 'mon_project_watchdog',
          title: 'Active Project Watchdog',
          scheduleLabel: 'Every 6 hours',
          prompt:
              'Review my saved projects in memory.json and highlight blockers or next concrete steps.',
        ),
      ];

  Future<File> _file(String name) async {
    final dir = await _baseDirProvider();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}/$name');
  }

  Future<MemoryDocument> loadMemory() async {
    final f = await _file('memory.json');
    if (!await f.exists()) {
      final initial = MemoryDocument.empty();
      await saveMemory(initial);
      return initial;
    }
    try {
      final map = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return MemoryDocument.fromJson(map);
    } catch (_) {
      return MemoryDocument.empty();
    }
  }

  Future<void> saveMemory(MemoryDocument doc) async {
    final f = await _file('memory.json');
    await f.writeAsString(
      const JsonEncoder.withIndent('  ').convert(doc.toJson()),
    );
  }

  Future<MemoryDocument> addFact({
    required String category,
    required String content,
    String? userName,
  }) async {
    final clean = content.trim();
    final doc = await loadMemory();
    final updatedName = (userName != null && userName.trim().isNotEmpty)
        ? userName.trim()
        : doc.userName;
    if (clean.isEmpty) {
      final next = doc.copyWith(userName: updatedName, lastUpdated: DateTime.now());
      await saveMemory(next);
      return next;
    }
    final exists = doc.facts.any(
      (f) => f.content.toLowerCase() == clean.toLowerCase(),
    );
    if (exists) return doc;

    final nextFacts = [
      MemoryFact(
        id: 'fact_${DateTime.now().microsecondsSinceEpoch}',
        category: category,
        content: clean,
        createdAt: DateTime.now(),
      ),
      ...doc.facts,
    ];
    final next = doc.copyWith(
      userName: updatedName,
      facts: nextFacts.take(80).toList(),
      lastUpdated: DateTime.now(),
    );
    await saveMemory(next);
    return next;
  }

  Future<MemoryDocument> deleteFact(String factId) async {
    final doc = await loadMemory();
    final next = doc.copyWith(
      facts: doc.facts.where((f) => f.id != factId).toList(),
      lastUpdated: DateTime.now(),
    );
    await saveMemory(next);
    return next;
  }

  Future<MemoryDocument> clearMemory() async {
    final empty = MemoryDocument.empty();
    await saveMemory(empty);
    return empty;
  }

  /// Automatically learns user name, preferences, and active projects from chat.
  Future<MemoryDocument> learnFromMessage(String userMessage) async {
    var doc = await loadMemory();
    final trimmed = userMessage.trim();
    if (trimmed.isEmpty) return doc;

    final nameMatch = RegExp(
      r'(?:my name is|call me|i am|என் பெயர்)\s+([A-Za-z\u0B80-\u0BFF][A-Za-z0-9_\u0B80-\u0BFF]*(?:\s+(?!(?:and|or|but|who|that|from|working|living|in|on|at|to|is|am|மற்றும்)\b)[A-Za-z\u0B80-\u0BFF][A-Za-z0-9_\u0B80-\u0BFF]*)?)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (nameMatch != null) {
      final candidate = nameMatch.group(1)!.trim();
      if (candidate.isNotEmpty && candidate.toLowerCase() != 'jarvis') {
        doc = await addFact(
          category: 'profile',
          content: 'User prefers to be addressed as $candidate',
          userName: candidate,
        );
      }
    }

    final prefMatch = RegExp(
      r'(?:i prefer|i like|my favorite|always reply|எனக்கு பிடிக்கும்)\s+(.{4,90})',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (prefMatch != null) {
      doc = await addFact(
        category: 'preference',
        content: trimmed,
      );
    }

    final projMatch = RegExp(
      r'(?:working on|building|my project|creating|நான் உருவாக்கும்)\s+(.{4,90})',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (projMatch != null) {
      doc = await addFact(
        category: 'project',
        content: trimmed,
      );
    }

    return doc;
  }

  String buildPromptContext(MemoryDocument doc) {
    if (doc.facts.isEmpty && doc.userName == 'Boss') return '';
    final buf = StringBuffer()..writeln('User Name: ${doc.userName}');
    for (final fact in doc.facts.take(15)) {
      buf.writeln('- [${fact.category}] ${fact.content}');
    }
    return buf.toString();
  }

  Future<List<ExecutionTrace>> loadTraces() async {
    final f = await _file('traces.json');
    if (!await f.exists()) return [];
    try {
      final list = jsonDecode(await f.readAsString()) as List;
      return list
          .map((e) => ExecutionTrace.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> recordTrace({
    required OpenJarvisMode mode,
    required String prompt,
    required String response,
    List<String> toolsUsed = const [],
    bool succeeded = true,
  }) async {
    final traces = await loadTraces();
    final preview =
        response.length > 160 ? '${response.substring(0, 160)}...' : response;
    final updated = [
      ExecutionTrace(
        id: 'tr_${DateTime.now().microsecondsSinceEpoch}',
        modeId: mode.name,
        prompt: prompt,
        responsePreview: preview,
        toolsUsed: toolsUsed,
        succeeded: succeeded,
        createdAt: DateTime.now(),
      ),
      ...traces,
    ].take(150).toList();
    final f = await _file('traces.json');
    await f.writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert(updated.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<JarvisSkill>> loadSkills() async {
    final f = await _file('skills.json');
    if (!await f.exists()) {
      final starters = catalogSkills.take(2).toList();
      await saveSkills(starters);
      return starters;
    }
    try {
      final list = jsonDecode(await f.readAsString()) as List;
      return list
          .map((e) => JarvisSkill.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSkills(List<JarvisSkill> skills) async {
    final f = await _file('skills.json');
    await f.writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert(skills.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<JarvisSkill>> installSkill(JarvisSkill skill) async {
    final current = await loadSkills();
    if (current.any((s) => s.id == skill.id)) return current;
    final next = [skill, ...current];
    await saveSkills(next);
    return next;
  }

  /// Mines repeated task patterns in `traces.json` into discovered skills (OpenJarvis Part 5).
  Future<List<JarvisSkill>> discoverSkills({int minTraces = 3}) async {
    final traces = await loadTraces();
    final existing = await loadSkills();
    final byMode = <String, List<ExecutionTrace>>{};
    for (final t in traces.where((t) => t.succeeded)) {
      byMode.putIfAbsent(t.modeId, () => []).add(t);
    }

    final result = List<JarvisSkill>.from(existing);
    for (final entry in byMode.entries) {
      if (entry.value.length < minTraces) continue;
      final skillId = 'discovered_${entry.key}';
      final mode = OpenJarvisMode.values.firstWhere(
        (m) => m.name == entry.key,
        orElse: () => OpenJarvisMode.chatSimple,
      );
      final samplePrompts = entry.value
          .take(3)
          .map((t) => t.prompt.replaceAll('\n', ' '))
          .toList();
      final discovered = JarvisSkill(
        id: skillId,
        name: '${mode.presetId}-habit',
        description:
            'Auto-discovered workflow from ${entry.value.length} ${mode.label} traces.',
        steps: [
          'Load user preferences & projects from memory.json.',
          'Activate ${mode.presetId} reasoning rules.',
          'Typical user pattern: "${samplePrompts.first}"',
        ],
        traceCount: entry.value.length,
        isDiscovered: true,
        sourceCatalog: 'traces.json',
      );
      final idx = result.indexWhere((s) => s.id == skillId);
      if (idx >= 0) {
        result[idx] = discovered.copyWith(
          isOptimized: result[idx].isOptimized,
          overlayTip: result[idx].overlayTip,
        );
      } else {
        result.insert(0, discovered);
      }
    }

    await saveSkills(result);
    return result;
  }

  /// Applies DSPy-style overlay improvements from best traces without overwriting base steps.
  Future<List<JarvisSkill>> optimizeSkills({int minTraces = 3}) async {
    final traces = await loadTraces();
    final skills = await loadSkills();
    final optimized = <JarvisSkill>[];

    for (final s in skills) {
      final matching = traces
          .where((t) =>
              t.succeeded &&
              (s.id.contains(t.modeId) ||
                  t.prompt.toLowerCase().contains(s.name.toLowerCase())))
          .toList();
      if (matching.length >= minTraces || s.traceCount >= minTraces) {
        final best = matching.isNotEmpty ? matching.first.prompt : s.description;
        optimized.add(
          s.copyWith(
            isOptimized: true,
            traceCount: matching.isNotEmpty ? matching.length : s.traceCount,
            overlayTip:
                'DSPy overlay (${matching.length} traces): Prioritize concise output & cite memory context; exemplar "$best".',
          ),
        );
      } else {
        optimized.add(s);
      }
    }

    await saveSkills(optimized);
    return optimized;
  }

  Future<List<ScheduledMonitorTask>> loadMonitors() async {
    final f = await _file('monitors.json');
    if (!await f.exists()) {
      await saveMonitors(defaultMonitors);
      return defaultMonitors;
    }
    try {
      final list = jsonDecode(await f.readAsString()) as List;
      return list
          .map((e) => ScheduledMonitorTask.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return defaultMonitors;
    }
  }

  Future<void> saveMonitors(List<ScheduledMonitorTask> tasks) async {
    final f = await _file('monitors.json');
    await f.writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert(tasks.map((e) => e.toJson()).toList()),
    );
  }
}
