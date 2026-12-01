import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../models/memory_skill_models.dart';
import '../services/feature_parsers.dart';
import '../services/memory_skill_service.dart';
import '../services/reminder_notification_service.dart';
import '../theme/boss_theme.dart';

class RemindersMonitorsScreen extends StatefulWidget {
  final List<ReminderItem> reminders;
  final MemorySkillService memorySkillService;
  final Future<void> Function(ReminderItem item) onAddReminder;
  final Future<void> Function(int id) onDeleteReminder;
  final void Function(String prompt) onRunMonitorInChat;

  const RemindersMonitorsScreen({
    super.key,
    required this.reminders,
    required this.memorySkillService,
    required this.onAddReminder,
    required this.onDeleteReminder,
    required this.onRunMonitorInChat,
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders & Scheduled Monitors'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: BossColors.amberGlow,
          tabs: [
            Tab(text: 'Reminders (${widget.reminders.length})'),
            Tab(text: 'Monitors (${_monitors.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildRemindersTab(),
          _buildMonitorsTab(),
        ],
      ),
    );
  }

  Widget _buildRemindersTab() {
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
            (r) => Card(
              child: ListTile(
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
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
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
        ),
        const SizedBox(height: 12),
        ..._monitors.map(
          (m) => Card(
            child: ListTile(
              title: Text(m.title),
              subtitle: Text(
                '${m.scheduleLabel}\n${m.prompt}',
                style: const TextStyle(fontSize: 12, color: BossColors.textMuted),
              ),
              isThreeLine: true,
              trailing: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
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
