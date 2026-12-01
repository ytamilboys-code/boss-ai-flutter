import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/memory_skill_models.dart';
import '../models/openjarvis_mode.dart';
import '../services/memory_skill_service.dart';
import '../theme/boss_theme.dart';
import '../widgets/antigem_surface.dart';

class MemorySkillsScreen extends StatefulWidget {
  final MemorySkillService service;
  final void Function(String prompt) onRunPromptInChat;
  final bool embedded;
  final bool showOpenJarvisModes;
  final OpenJarvisMode? activeMode;
  final ValueChanged<OpenJarvisMode>? onSelectMode;
  final ValueChanged<OpenJarvisMode>? onRunModeStarter;
  final VoidCallback? onSwitchToChat;

  const MemorySkillsScreen({
    super.key,
    required this.service,
    required this.onRunPromptInChat,
    this.embedded = false,
    this.showOpenJarvisModes = false,
    this.activeMode,
    this.onSelectMode,
    this.onRunModeStarter,
    this.onSwitchToChat,
  });

  @override
  State<MemorySkillsScreen> createState() => _MemorySkillsScreenState();
}

class _MemorySkillsScreenState extends State<MemorySkillsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  MemoryDocument _memory = MemoryDocument.empty();
  List<JarvisSkill> _skills = [];
  List<ExecutionTrace> _traces = [];
  bool _loading = true;
  final _factCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  String _selectedCategory = 'fact';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: widget.showOpenJarvisModes ? 4 : 3,
      vsync: this,
    );
    _reload();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _factCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final m = await widget.service.loadMemory();
    final s = await widget.service.loadSkills();
    final t = await widget.service.loadTraces();
    if (!mounted) return;
    setState(() {
      _memory = m;
      _nameCtrl.text = m.userName;
      _skills = s;
      _traces = t;
      _loading = false;
    });
  }

  Future<void> _addFact() async {
    final text = _factCtrl.text.trim();
    if (text.isEmpty && _nameCtrl.text.trim() == _memory.userName) return;
    final updated = await widget.service.addFact(
      category: _selectedCategory,
      content: text,
      userName: _nameCtrl.text.trim(),
    );
    _factCtrl.clear();
    if (mounted) setState(() => _memory = updated);
  }

  Future<void> _discoverSkills() async {
    final discovered = await widget.service.discoverSkills(minTraces: 2);
    if (!mounted) return;
    setState(() => _skills = discovered);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skill discovery scanned ${_traces.length} traces (${discovered.length} skills).',
        ),
      ),
    );
  }

  Future<void> _optimizeSkills() async {
    final optimized = await widget.service.optimizeSkills(minTraces: 2);
    if (!mounted) return;
    setState(() => _skills = optimized);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('DSPy skill optimization overlays updated.'),
      ),
    );
  }

  void _runInChat(String prompt) {
    if (widget.embedded) {
      widget.onSwitchToChat?.call();
    } else {
      Navigator.pop(context);
    }
    widget.onRunPromptInChat(prompt);
  }

  void _showSkillMarkdown(JarvisSkill skill) {
    final md = skill.toSkillMarkdown();
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: BossColors.surfaceGlass,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BossColors.borderCrisp, width: 1),
        ),
        title: Text(skill.name, style: const TextStyle(color: BossColors.amberGlow)),
        content: SingleChildScrollView(
          child: SelectableText(
            md,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: md));
              Navigator.pop(context);
            },
            child: const Text('Copy SKILL.md'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _runInChat('Use skill "${skill.name}": ${skill.description}');
            },
            child: const Text('Use in Chat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabBar = Container(
      decoration: const BoxDecoration(
        color: BossColors.bgCanvas,
        border: Border(
          bottom: BorderSide(color: BossColors.borderSubtle, width: 1),
        ),
      ),
      child: TabBar(
        controller: _tabs,
        isScrollable: widget.showOpenJarvisModes,
        indicatorColor: BossColors.amberGlow,
        labelColor: BossColors.amberBright,
        unselectedLabelColor: BossColors.textMuted,
        tabs: [
          if (widget.showOpenJarvisModes) const Tab(text: 'OpenJarvis Modes'),
          Tab(text: 'memory.json (${_memory.facts.length})'),
          Tab(text: 'Skills (${_skills.length})'),
          Tab(text: 'Traces (${_traces.length})'),
        ],
      ),
    );

    final tabViews = _loading
        ? const Center(child: CircularProgressIndicator())
        : TabBarView(
            controller: _tabs,
            children: [
              if (widget.showOpenJarvisModes) _buildModesTab(),
              _buildMemoryTab(),
              _buildSkillsTab(),
              _buildTracesTab(),
            ],
          );

    if (widget.embedded) {
      return Column(
        children: [
          tabBar,
          Expanded(child: tabViews),
        ],
      );
    }

    return Scaffold(
      backgroundColor: BossColors.bgCanvas,
      appBar: AppBar(
        title: const Text('Self-Learning Memory & Skills'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: tabBar,
        ),
      ),
      body: tabViews,
    );
  }

  Widget _buildModesTab() {
    final active = widget.activeMode ?? OpenJarvisMode.chatSimple;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            'OpenJarvis Agent Presets',
            style: TextStyle(
              color: BossColors.amberGlow,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
        ),
        ...OpenJarvisMode.values.map((m) {
          final isSelected = active == m;
          return AntiGemGlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            borderColor: isSelected
                ? BossColors.amberGlow.withValues(alpha: 0.6)
                : BossColors.borderCrisp,
            glowColor: isSelected ? BossColors.amberGlow : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AntiGemStatusDot(
                      color: isSelected
                          ? BossColors.amberGlow
                          : BossColors.blueCore,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        m.label,
                        style: const TextStyle(
                          color: BossColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    AntiGemPill(
                      label: m.presetId,
                      active: isSelected,
                      accentColor: BossColors.amberGlow,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  m.description,
                  style: const TextStyle(
                    color: BossColors.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        widget.onSelectMode?.call(m);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Mode set to ${m.label}')),
                        );
                      },
                      child: Text(isSelected ? 'Active Mode' : 'Set Active'),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: BossColors.amberGlow,
                        foregroundColor: BossColors.bgDark,
                      ),
                      onPressed: () {
                        if (widget.onRunModeStarter != null) {
                          widget.onRunModeStarter!(m);
                        } else {
                          widget.onSelectMode?.call(m);
                          _runInChat(m.starterPrompt);
                        }
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Run in Chat'),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMemoryTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        AntiGemGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Persistent Memory (memory.json)',
                style: TextStyle(
                  color: BossColors.amberGlow,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Boss / User Name'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addFact,
                    child: const Text('Save'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: ['fact', 'preference', 'project', 'profile']
                    .map((c) => ChoiceChip(
                          label: Text(c),
                          selected: _selectedCategory == c,
                          onSelected: (_) => setState(() => _selectedCategory = c),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _factCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Add preference, project, or fact',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _addFact,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      final raw = const JsonEncoder.withIndent('  ')
                          .convert(_memory.toJson());
                      Clipboard.setData(ClipboardData(text: raw));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('memory.json copied!')),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy memory.json'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final cleared = await widget.service.clearMemory();
                      if (mounted) setState(() => _memory = cleared);
                    },
                    icon: const Icon(
                      Icons.delete_outline,
                      color: BossColors.errorCoral,
                      size: 16,
                    ),
                    label: const Text(
                      'Clear Memory',
                      style: TextStyle(color: BossColors.errorCoral),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_memory.facts.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No saved facts yet. Chat with Jarvis about your projects or preferences and they will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: BossColors.textMuted),
              ),
            ),
          )
        else
          ..._memory.facts.map(
            (f) => AntiGemGlassCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Chip(label: Text(f.category)),
                title: Text(f.content),
                trailing: IconButton(
                  icon: const Icon(Icons.close, color: BossColors.textMuted),
                  onPressed: () async {
                    final next = await widget.service.deleteFact(f.id);
                    if (mounted) setState(() => _memory = next);
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSkillsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: BossColors.amberGlow,
                foregroundColor: BossColors.bgDark,
              ),
              onPressed: _discoverSkills,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Discover Skills (from Traces)'),
            ),
            OutlinedButton.icon(
              onPressed: _optimizeSkills,
              icon: const Icon(Icons.tune, color: BossColors.blueCore),
              label: const Text('Optimize Skills (DSPy)'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._skills.map(
          (skill) => AntiGemGlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            onTap: () => _showSkillMarkdown(skill),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      skill.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: BossColors.blueBright,
                      ),
                    ),
                  ),
                  if (skill.isDiscovered)
                    const Chip(label: Text('DISCOVERED')),
                  if (skill.isOptimized)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Chip(label: Text('OPTIMIZED')),
                    ),
                ],
              ),
              subtitle: Text(
                '${skill.description}\nSource: ${skill.sourceCatalog} • ${skill.steps.length} steps',
                style: const TextStyle(color: BossColors.textMuted, fontSize: 12),
              ),
              isThreeLine: true,
            ),
          ),
        ),
        const Divider(height: 28),
        const Text(
          'OpenJarvis & Video Skill Catalog',
          style: TextStyle(color: BossColors.amberGlow, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...MemorySkillService.catalogSkills.map(
          (cat) => AntiGemGlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(cat.name),
              subtitle: Text(cat.description, style: const TextStyle(fontSize: 12)),
              trailing: TextButton(
                onPressed: () async {
                  final next = await widget.service.installSkill(cat);
                  if (mounted) setState(() => _skills = next);
                },
                child: Text(
                  _skills.any((s) => s.id == cat.id) ? 'Installed' : 'Install',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTracesTab() {
    if (_traces.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No execution traces recorded yet. Every task you run with Jarvis creates a local trace here so skill discovery can learn your workflow.',
            textAlign: TextAlign.center,
            style: TextStyle(color: BossColors.textMuted),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      itemCount: _traces.length,
      itemBuilder: (_, idx) {
        final t = _traces[idx];
        return AntiGemGlassCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              t.succeeded ? Icons.bolt : Icons.error_outline,
              color: t.succeeded ? BossColors.blueCore : BossColors.errorCoral,
            ),
            title: Text(t.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              '[${t.modeId}] ${t.responsePreview}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: BossColors.textMuted),
            ),
          ),
        );
      },
    );
  }
}
