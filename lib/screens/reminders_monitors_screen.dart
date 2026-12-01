import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../models/memory_skill_models.dart';
import '../services/feature_parsers.dart';
import '../services/memory_skill_service.dart';
import '../services/reminder_notification_service.dart';
import '../theme/boss_theme.dart';
import '../widgets/antigem_surface.dart';

class RemindersMonitorsScreen extends StatefulWidget {
  final List<ReminderItem> reminders;
  final MemorySkillService memorySkillService;
  final Future<void> Function(ReminderItem item) onAddReminder;
  final Future<void> Function(int id) onDeleteReminder;
  final void Function(String prompt) onRunMonitorInChat;
  final bool embedded;
  final VoidCallback? onSwitchToChat;
  final void Function(String command)? onQuickAutomationCommand;

  const RemindersMonitorsScreen({
    super.key,
    required this.reminders,
    required this.memorySkillService,
    required this.onAddReminder,
    required this.onDeleteReminder,
    required this.onRunMonitorInChat,
    this.embedded = false,
    this.onSwitchToChat,
    this.onQuickAutomationCommand,
  });

  @override
  State<RemindersMonitorsScreen> createState() =>
      _RemindersMonitorsScreenState();
}

class _RemindersMonitorsScreenState extends State<RemindersMonitorsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _remCtrl = TextEditingController();
  final _monTitleCtrl = TextEditingController();
  final _monPromptCtrl = TextEditingController();
  List<ScheduledMonitorTask> _monitors = [];
  String? _parseError;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadMonitors();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _remCtrl.dispose();
    _monTitleCtrl.dispose();
    _monPromptCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMonitors() async {
    final m = await widget.memorySkillService.loadMonitors();
    if (mounted) setState(() => _monitors = m);
  }

  Future<void> _createNaturalReminder() async {
    final parsed = FeatureParsers.reminder(_remCtrl.text);
    if (parsed == null) {
      setState(() {
        _parseError =
            'Could not parse date/time. Try: "Remind me in 15 mins to check build" or "நாளை காலை 8 மணிக்கு gym நினைவூட்டு".';
      });
      return;
    }
    setState(() => _parseError = null);
    final item = ReminderItem(
      id: parsed.at.millisecondsSinceEpoch ~/ 1000,
      title: parsed.title,
      at: parsed.at,
    );
    await widget.onAddReminder(item);
    _remCtrl.clear();
    if (mounted) setState(() {});
  }

  Future<void> _addMonitor() async {
    final title = _monTitleCtrl.text.trim();
    final prompt = _monPromptCtrl.text.trim();
    if (title.isEmpty || prompt.isEmpty) return;
    final next = [
      ScheduledMonitorTask(
        id: 'mon_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        scheduleLabel: 'On Demand / Periodic',
        prompt: prompt,
      ),
      ..._monitors,
    ];
    await widget.memorySkillService.saveMonitors(next);
    _monTitleCtrl.clear();
    _monPromptCtrl.clear();
    if (mounted) setState(() => _monitors = next);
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
        indicatorColor: BossColors.amberGlow,
        labelColor: BossColors.amberBright,
        unselectedLabelColor: BossColors.textMuted,
        tabs: [
          Tab(text: 'Reminders (${widget.reminders.length})'),
          Tab(text: 'Monitors & Actions (${_monitors.length})'),
        ],
      ),
    );

    final tabViews = TabBarView(
      controller: _tabs,
      children: [
        _buildRemindersTab(),
        _buildMonitorsTab(),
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
        title: const Text('Reminders & Scheduled Monitors'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: tabBar,
        ),
      ),
      body: tabViews,
    );
  }

  Widget _buildRemindersTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        AntiGemGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tamil / English / Tanglish Reminder',
                style: TextStyle(
                  color: BossColors.amberGlow,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _remCtrl,
                decoration: const InputDecoration(
                  hintText: 'e.g. "Remind me in 20 mins to drink water"',
                ),
              ),
              if (_parseError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _parseError!,
                  style: const TextStyle(color: BossColors.errorCoral, fontSize: 12),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    onPressed: _createNaturalReminder,
                    icon: const Icon(Icons.alarm_add),
                    label: const Text('Schedule Reminder'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ReminderNotificationService().showInstant(
                        id: 99999,
                        title: 'KETTVAN Jarvis Test',
                        body: 'Notifications are active, Boss!',
                      );
                    },
                    icon: const Icon(Icons.notifications_active),
                    label: const Text('Test Alert'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (widget.reminders.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No scheduled reminders yet.',
                style: TextStyle(color: BossColors.textMuted),
              ),
            ),
          )
        else
          ...widget.reminders.map(
            (r) => AntiGemGlassCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.alarm, color: BossColors.amberGlow),
                title: Text(r.title),
                subtitle: Text(
                  '${r.at.toLocal()}',
                  style: const TextStyle(color: BossColors.textMuted, fontSize: 12),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: BossColors.errorCoral),
                  onPressed: () async {
                    await widget.onDeleteReminder(r.id);
                    if (mounted) setState(() {});
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMonitorsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        if (widget.onQuickAutomationCommand != null) ...[
          AntiGemGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quick Phone & Jarvis Automations',
                  style: TextStyle(
                    color: BossColors.amberGlow,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ('Open Settings', 'open settings', Icons.settings_applications),
                    ('Open YouTube', 'open youtube', Icons.play_circle_outline),
                    ('Open Maps', 'open maps', Icons.map_outlined),
                    ('Remind 15m', 'Remind me in 15 mins to check status', Icons.alarm_on),
                  ]
                      .map(
                        (item) => AntiGemPill(
                          leading: Icon(item.$3, size: 14, color: BossColors.blueCore),
                          label: item.$1,
                          onTap: () {
                            widget.onSwitchToChat?.call();
                            widget.onQuickAutomationCommand?.call(item.$2);
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        AntiGemGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add OpenJarvis Scheduled Monitor',
                style: TextStyle(
                  color: BossColors.blueCore,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _monTitleCtrl,
                decoration: const InputDecoration(labelText: 'Monitor Title'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _monPromptCtrl,
                decoration: const InputDecoration(labelText: 'Monitor Prompt'),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _addMonitor,
                icon: const Icon(Icons.add_task),
                label: const Text('Add Monitor'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._monitors.map(
          (m) => AntiGemGlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m.title),
              subtitle: Text(
                '${m.scheduleLabel}\n${m.prompt}',
                style: const TextStyle(fontSize: 12, color: BossColors.textMuted),
              ),
              isThreeLine: true,
              trailing: FilledButton(
                onPressed: () {
                  if (widget.embedded) {
                    widget.onSwitchToChat?.call();
                  } else {
                    Navigator.pop(context);
                  }
                  widget.onRunMonitorInChat(m.prompt);
                },
                child: const Text('Run'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
