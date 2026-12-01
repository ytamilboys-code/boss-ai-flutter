import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/chat_message.dart';

class ReminderNotificationService {
  static final ReminderNotificationService _instance =
      ReminderNotificationService._internal();
  factory ReminderNotificationService() => _instance;
  ReminderNotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await init();
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await androidImpl?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> scheduleReminder(ReminderItem item) async {
    await init();
    if (!item.at.isAfter(DateTime.now())) return;
    final scheduledUtc = tz.TZDateTime.from(item.at.toUtc(), tz.UTC);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'boss_ai_reminders',
        'KETTVAN Jarvis Reminders',
        channelDescription:
            'Scheduled Tamil, English, and Tanglish reminders from BOSS AI.',
        importance: Importance.max,
        priority: Priority.high,
        color: Color(0xFFFFB300),
      ),
    );
    await _plugin.zonedSchedule(
      item.id,
      'KETTVAN Reminder, Boss',
      item.title,
      scheduledUtc,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelReminder(int id) async {
    await init();
    await _plugin.cancel(id);
  }

  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
  }) async {
    await init();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'boss_ai_briefings',
        'KETTVAN Briefings & Monitors',
        channelDescription: 'Morning briefings and scheduled monitor alerts.',
        importance: Importance.high,
        priority: Priority.high,
        color: Color(0xFF29B6F6),
      ),
    );
    await _plugin.show(id, title, body, details);
  }
}
