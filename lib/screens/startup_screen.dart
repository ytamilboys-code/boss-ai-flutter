import 'package:flutter/material.dart';
import '../l10n/localization.dart';
import '../theme/boss_theme.dart';
import '../widgets/glitter_overlay.dart';
import '../widgets/kettvan_armor_robot.dart';

class StartupScreen extends StatefulWidget {
  final AnimationMode animationMode;
  final bool glitterEnabled;
  final bool useVectorRobot;
  final Future<String> Function() onInitVault;
  final Future<String> Function() onCheckMemory;
  final Future<String> Function() onCheckProvider;
  final VoidCallback onFinished;

  const StartupScreen({
    super.key,
    required this.animationMode,
    required this.glitterEnabled,
    this.useVectorRobot = true,
    required this.onInitVault,
    required this.onCheckMemory,
    required this.onCheckProvider,
    required this.onFinished,
  });

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  String _vaultStatus = 'Initializing encrypted vault...';
  String _memoryStatus = 'Loading memory.json & skills...';
  String _aiStatus = 'Checking AI brain...';
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _runBoot();
  }

  Future<void> _runBoot() async {
    final v = await widget.onInitVault();
    if (!mounted) return;
    setState(() => _vaultStatus = v);
    await Future<void>.delayed(const Duration(milliseconds: 180));

    final m = await widget.onCheckMemory();
    if (!mounted) return;
    setState(() => _memoryStatus = m);
    await Future<void>.delayed(const Duration(milliseconds: 180));

    final a = await widget.onCheckProvider();
    if (!mounted) return;
    setState(() {
      _aiStatus = a;
      _ready = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (mounted) widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BossColors.bgDark,
      body: Stack(
        children: [
          GlitterOverlay(
            enabled: widget.glitterEnabled,
            animationMode: widget.animationMode,
            particleCount: 38,
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'JARVIS • OPENJARVIS • KETTVAN',
                            style: TextStyle(
                              color: BossColors.amberGlow,
                              fontSize: 11,
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'BOSS AI COMMAND',
                            style: TextStyle(
                              color: BossColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: widget.onFinished,
                        child: const Text(
                          'Skip',
                          style: TextStyle(color: BossColors.blueCore),
                        ),
                      ),
                    ],
                  ),
                  KettvanArmorRobot(
                    state: _ready ? RobotState.idle : RobotState.thinking,
                    animationMode: widget.animationMode,
                    glitterEnabled: widget.glitterEnabled,
                    useVectorRobot: widget.useVectorRobot,
                    fullBody: true,
                    size: 250,
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: BossColors.cardDark,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: BossColors.amberGlow.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bootRow('1', _vaultStatus, BossColors.blueCore),
                        const SizedBox(height: 6),
                        _bootRow('2', _memoryStatus, BossColors.amberBright),
                        const SizedBox(height: 6),
                        _bootRow('3', _aiStatus, BossColors.textMuted),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: BossColors.amberGlow,
                              foregroundColor: BossColors.bgDark,
                            ),
                            onPressed: widget.onFinished,
                            child: Text(
                              _ready ? 'ENTER JARVIS CORE' : 'CONTINUE',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bootRow(String idx, String text, Color color) => Row(
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.16),
              border: Border.all(color: color.withValues(alpha: 0.55)),
            ),
            child: Text(
              idx,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12.5),
            ),
          ),
        ],
      );
}
