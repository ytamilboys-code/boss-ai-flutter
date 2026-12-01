import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/memory_skill_models.dart';
import '../services/memory_skill_service.dart';
import '../theme/boss_theme.dart';

class MemorySkillsScreen extends StatefulWidget {
  final MemorySkillService service;
  final void Function(String prompt) onRunPromptInChat;

  const MemorySkillsScreen({
    super.key,
    required this.service,
    required this.onRunPromptInChat,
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
    _tabs = TabController(length: 3, vsync: this);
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

  void _showSkillMarkdown(JarvisSkill skill) {
    final md = skill.toSkillMarkdown();
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: BossColors.cardDark,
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
              Navigator.pop(context);
              widget.onRunPromptInChat(
                'Use skill "${skill.name}": ${skill.description}',
              );
            },
            child: const Text('Use in Chat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Self-Learning Memory & Skills'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: BossColors.amberGlow,
          tabs: [
            Tab(text: 'memory.json (${_memory.facts.length})'),
            Tab(text: 'Skills (${_skills.length})'),
            Tab(text: 'Traces (${_traces.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabs,
              children: [
                _buildMemoryTab(),
                _buildSkillsTab(),
                _buildTracesTab(),
              ],
            ),
    );
  }

  Widget _buildMemoryTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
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
                const SizedBox(height: 8),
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
                      icon: const Icon(Icons.delete_outline, color: BossColors.errorCoral, size: 16),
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
            (f) => Card(
              child: ListTile(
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
      padding: const EdgeInsets.all(16),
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
          (skill) => Card(
            child: ListTile(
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
              onTap: () => _showSkillMarkdown(skill),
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
          (cat) => Card(
            child: ListTile(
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
      padding: const EdgeInsets.all(12),
      itemCount: _traces.length,
      itemBuilder: (_, idx) {
        final t = _traces[idx];
        return Card(
          child: ListTile(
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
