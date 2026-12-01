import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'theme/boss_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BossAiApp());
}

class BossAiApp extends StatelessWidget {
  final bool showStartup;

  const BossAiApp({super.key, this.showStartup = true});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BOSS AI • KETTVAN',
      debugShowCheckedModeBanner: false,
      theme: buildBossTheme(),
      home: HomeScreen(showStartup: showStartup),
    );
  }
}
