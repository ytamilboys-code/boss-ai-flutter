import 'package:boss_ai/l10n/localization.dart';
import 'package:boss_ai/models/memory_skill_models.dart';
import 'package:boss_ai/models/openjarvis_mode.dart';
import 'package:boss_ai/screens/home_screen.dart';
import 'package:boss_ai/services/memory_skill_service.dart';
import 'package:boss_ai/services/voice_service.dart';
import 'package:boss_ai/theme/boss_theme.dart';
import 'package:boss_ai/widgets/jarvis_voice_orb_hud.dart';
import 'package:boss_ai/widgets/kettvan_armor_robot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemorySkillService extends MemorySkillService {
  MemoryDocument _doc = MemoryDocument.empty();
  List<JarvisSkill> _skills = MemorySkillService.catalogSkills.take(2).toList();
  final List<ExecutionTrace> _traces = [];
  List<ScheduledMonitorTask> _monitors = MemorySkillService.defaultMonitors;

  @override
  Future<MemoryDocument> loadMemory() async => _doc;

  @override
  Future<void> saveMemory(MemoryDocument doc) async {
    _doc = doc;
  }

  @override
  Future<List<JarvisSkill>> loadSkills() async => _skills;

  @override
  Future<void> saveSkills(List<JarvisSkill> skills) async {
    _skills = skills;
  }

  @override
  Future<List<ExecutionTrace>> loadTraces() async => _traces;

  @override
  Future<List<ScheduledMonitorTask>> loadMonitors() async => _monitors;

  @override
  Future<void> saveMonitors(List<ScheduledMonitorTask> tasks) async {
    _monitors = tasks;
  }
}

class _NoOpVoiceService extends VoiceService {
  @override
  void configureHandlers({
    required void Function() onStart,
    required void Function() onComplete,
  }) {}

  @override
  Future<void> stop() async {}

  @override
  Future<String> speak({
    required String text,
    required double speed,
    required double pitch,
    bool useElevenLabs = false,
    String elevenLabsApiKey = '',
    String elevenLabsVoiceId = '',
  }) async =>
      'noop';
}

void main() {
  test('BossColors uses #040812 backdrop with amber and deep blue and zero green', () {
    expect(BossColors.bgDark, const Color(0xFF040812));
    expect(BossColors.bgCanvas, const Color(0xFF090D16));
    expect(BossColors.surfaceGlass, const Color(0xFF111827));
    expect(BossColors.amberGlow, const Color(0xFFFFB300));
    expect(BossColors.blueCore, const Color(0xFF29B6F6));
  });

  testWidgets('KettvanArmorRobot renders all 4 core Jarvis states', (tester) async {
    for (final state in [
      RobotState.idle,
      RobotState.listening,
      RobotState.thinking,
      RobotState.speaking,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildBossTheme(),
          home: Scaffold(
            body: Center(
              child: KettvanArmorRobot(
                state: state,
                animationMode: AnimationMode.reducedMotion,
                glitterEnabled: false,
                useVectorRobot: true,
              ),
            ),
          ),
        ),
      );
      expect(find.text(state.badge), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    }
  });

  test('JarvisVoiceOrbHud formats concise 2-6 word status for all states', () {
    for (final state in RobotState.values) {
      final status = JarvisVoiceOrbHud.formatShortStatus(
        state: state,
        providerShortName: 'Gemini',
      );
      final words =
          status.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      expect(words.length, inInclusiveRange(2, 6));
    }
  });

  testWidgets('AntiGem HomeScreen renders top pills, collapsible orb HUD, and 5-tab rail', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBossTheme(),
        home: HomeScreen(
          showStartup: false,
          memorySkillService: _InMemorySkillService(),
          voiceService: _NoOpVoiceService(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('top_provider_pill')), findsOneWidget);
    expect(find.byKey(const ValueKey('top_mode_pill')), findsOneWidget);
    expect(find.byKey(const ValueKey('top_new_chat_btn')), findsOneWidget);
    expect(find.text('Jarvis ready, Boss'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      expect(find.byKey(ValueKey('rail_tab_$i')), findsOneWidget);
    }

    // Expand Jarvis Voice Orb HUD
    await tester.tap(find.byKey(const ValueKey('orb_hud_expand_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(RobotState.idle.badge), findsOneWidget);

    // Collapse back
    await tester.tap(find.byKey(const ValueKey('orb_hud_expand_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Switch across bottom quick-switch rail tabs (OpenJarvis -> Video Studio -> Automation -> Settings -> Chat)
    await tester.tap(find.byKey(const ValueKey('rail_tab_1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text(OpenJarvisMode.morningBriefing.label), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rail_tab_2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('8-Stage AI Video Studio'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rail_tab_3')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Tamil / English / Tanglish Reminder'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rail_tab_4')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Multi-Provider AI Brain (Encrypted Vault)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rail_tab_0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Jarvis ready, Boss'), findsOneWidget);
  });
}
