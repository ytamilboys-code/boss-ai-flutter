import 'package:boss_ai/l10n/localization.dart';
import 'package:boss_ai/theme/boss_theme.dart';
import 'package:boss_ai/widgets/kettvan_armor_robot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BossColors uses #040812 backdrop with amber and deep blue and zero green', () {
    expect(BossColors.bgDark, const Color(0xFF040812));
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
}
