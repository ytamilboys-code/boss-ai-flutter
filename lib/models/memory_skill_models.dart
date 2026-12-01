class MemoryFact {
  final String id;
  final String category; // profile | preference | project | fact
  final String content;
  final DateTime createdAt;

  const MemoryFact({
    required this.id,
    required this.category,
    required this.content,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
      };

  factory MemoryFact.fromJson(Map<String, dynamic> json) => MemoryFact(
        id: (json['id'] ?? '').toString(),
        category: (json['category'] ?? 'fact').toString(),
        content: (json['content'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
            DateTime.now(),
      );
}

class MemoryDocument {
  final String userName;
  final List<MemoryFact> facts;
  final List<String> indexedNotes;
  final DateTime lastUpdated;

  const MemoryDocument({
    required this.userName,
    required this.facts,
    required this.indexedNotes,
    required this.lastUpdated,
  });

  factory MemoryDocument.empty() => MemoryDocument(
        userName: 'Boss',
        facts: const [],
        indexedNotes: const [],
        lastUpdated: DateTime.now(),
      );

  MemoryDocument copyWith({
    String? userName,
    List<MemoryFact>? facts,
    List<String>? indexedNotes,
    DateTime? lastUpdated,
  }) =>
      MemoryDocument(
        userName: userName ?? this.userName,
        facts: facts ?? this.facts,
        indexedNotes: indexedNotes ?? this.indexedNotes,
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );

  Map<String, dynamic> toJson() => {
        'userName': userName,
        'facts': facts.map((e) => e.toJson()).toList(),
        'indexedNotes': indexedNotes,
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  factory MemoryDocument.fromJson(Map<String, dynamic> json) => MemoryDocument(
        userName: (json['userName'] ?? 'Boss').toString(),
        facts: (json['facts'] as List?)
                ?.map((e) => MemoryFact.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        indexedNotes: (json['indexedNotes'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        lastUpdated: DateTime.tryParse((json['lastUpdated'] ?? '').toString()) ??
            DateTime.now(),
      );
}

class ExecutionTrace {
  final String id;
  final String modeId;
  final String prompt;
  final String responsePreview;
  final List<String> toolsUsed;
  final bool succeeded;
  final DateTime createdAt;

  const ExecutionTrace({
    required this.id,
    required this.modeId,
    required this.prompt,
    required this.responsePreview,
    required this.toolsUsed,
    required this.succeeded,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'modeId': modeId,
        'prompt': prompt,
        'responsePreview': responsePreview,
        'toolsUsed': toolsUsed,
        'succeeded': succeeded,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ExecutionTrace.fromJson(Map<String, dynamic> json) => ExecutionTrace(
        id: (json['id'] ?? '').toString(),
        modeId: (json['modeId'] ?? 'chatSimple').toString(),
        prompt: (json['prompt'] ?? '').toString(),
        responsePreview: (json['responsePreview'] ?? '').toString(),
        toolsUsed: (json['toolsUsed'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        succeeded: json['succeeded'] != false,
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
            DateTime.now(),
      );
}

class JarvisSkill {
  final String id;
  final String name;
  final String description;
  final List<String> steps;
  final List<String> neverRules;
  final int traceCount;
  final String overlayTip;
  final bool isDiscovered;
  final bool isOptimized;
  final String sourceCatalog;

  const JarvisSkill({
    required this.id,
    required this.name,
    required this.description,
    required this.steps,
    this.neverRules = const [],
    this.traceCount = 0,
    this.overlayTip = '',
    this.isDiscovered = false,
    this.isOptimized = false,
    this.sourceCatalog = 'local',
  });

  JarvisSkill copyWith({
    String? name,
    String? description,
    List<String>? steps,
    List<String>? neverRules,
    int? traceCount,
    String? overlayTip,
    bool? isDiscovered,
    bool? isOptimized,
    String? sourceCatalog,
  }) =>
      JarvisSkill(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        steps: steps ?? this.steps,
        neverRules: neverRules ?? this.neverRules,
        traceCount: traceCount ?? this.traceCount,
        overlayTip: overlayTip ?? this.overlayTip,
        isDiscovered: isDiscovered ?? this.isDiscovered,
        isOptimized: isOptimized ?? this.isOptimized,
        sourceCatalog: sourceCatalog ?? this.sourceCatalog,
      );

  String toSkillMarkdown() {
    final buf = StringBuffer()
      ..writeln('---')
      ..writeln('name: $name')
      ..writeln('description: $description')
      ..writeln('---')
      ..writeln()
      ..writeln('# $name')
      ..writeln()
      ..writeln('## Steps');
    for (var i = 0; i < steps.length; i++) {
      buf.writeln('${i + 1}. ${steps[i]}');
    }
    if (neverRules.isNotEmpty) {
      buf.writeln();
      buf.writeln('## Never');
      for (final r in neverRules) {
        buf.writeln('- $r');
      }
    }
    if (overlayTip.isNotEmpty) {
      buf.writeln();
      buf.writeln('## DSPy Optimization Overlay');
      buf.writeln('- $overlayTip');
    }
    return buf.toString();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'steps': steps,
        'neverRules': neverRules,
        'traceCount': traceCount,
        'overlayTip': overlayTip,
        'isDiscovered': isDiscovered,
        'isOptimized': isOptimized,
        'sourceCatalog': sourceCatalog,
      };

  factory JarvisSkill.fromJson(Map<String, dynamic> json) => JarvisSkill(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        steps:
            (json['steps'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        neverRules: (json['neverRules'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        traceCount: (json['traceCount'] as num?)?.toInt() ?? 0,
        overlayTip: (json['overlayTip'] ?? '').toString(),
        isDiscovered: json['isDiscovered'] == true,
        isOptimized: json['isOptimized'] == true,
        sourceCatalog: (json['sourceCatalog'] ?? 'local').toString(),
      );
}

class ScheduledMonitorTask {
  final String id;
  final String title;
  final String scheduleLabel;
  final String prompt;
  final bool enabled;
  final DateTime? lastRunAt;
  final String lastSummary;

  const ScheduledMonitorTask({
    required this.id,
    required this.title,
    required this.scheduleLabel,
    required this.prompt,
    this.enabled = true,
    this.lastRunAt,
    this.lastSummary = '',
  });

  ScheduledMonitorTask copyWith({
    String? title,
    String? scheduleLabel,
    String? prompt,
    bool? enabled,
    DateTime? lastRunAt,
    String? lastSummary,
  }) =>
      ScheduledMonitorTask(
        id: id,
        title: title ?? this.title,
        scheduleLabel: scheduleLabel ?? this.scheduleLabel,
        prompt: prompt ?? this.prompt,
        enabled: enabled ?? this.enabled,
        lastRunAt: lastRunAt ?? this.lastRunAt,
        lastSummary: lastSummary ?? this.lastSummary,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'scheduleLabel': scheduleLabel,
        'prompt': prompt,
        'enabled': enabled,
        'lastRunAt': lastRunAt?.toIso8601String(),
        'lastSummary': lastSummary,
      };

  factory ScheduledMonitorTask.fromJson(Map<String, dynamic> json) =>
      ScheduledMonitorTask(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        scheduleLabel: (json['scheduleLabel'] ?? 'Every 24h').toString(),
        prompt: (json['prompt'] ?? '').toString(),
        enabled: json['enabled'] != false,
        lastRunAt: DateTime.tryParse((json['lastRunAt'] ?? '').toString()),
        lastSummary: (json['lastSummary'] ?? '').toString(),
      );
}
