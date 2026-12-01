import 'package:flutter/material.dart';
import '../l10n/localization.dart';
import '../models/openjarvis_mode.dart';
import '../theme/boss_theme.dart';
import 'antigem_surface.dart';
import 'kettvan_armor_robot.dart';

class JarvisVoiceOrbHud extends StatefulWidget {
  final RobotState robotState;
  final String statusText;
  final String subtitleText;
  final AnimationMode animationMode;
  final bool glitterEnabled;
  final bool useVectorRobot;
  final bool fullBody;
  final bool rawMode;
  final bool wakeWordEnabled;
  final bool autoSpeak;
  final bool busy;
  final OpenJarvisMode activeMode;
  final bool expanded;
  final bool isWide;
  final VoidCallback onToggleExpanded;
  final VoidCallback onOrbTap;
  final VoidCallback onToggleWakeWord;
  final VoidCallback onToggleAutoSpeak;
  final VoidCallback onToggleFullBody;
  final VoidCallback onToggleRawMode;
  final ValueChanged<OpenJarvisMode> onSelectMode;
  final VoidCallback onRunModeStarter;

  const JarvisVoiceOrbHud({
    super.key,
    required this.robotState,
    required this.statusText,
    required this.subtitleText,
    required this.animationMode,
    required this.glitterEnabled,
    required this.useVectorRobot,
    required this.fullBody,
    required this.rawMode,
    required this.wakeWordEnabled,
    required this.autoSpeak,
    required this.busy,
    required this.activeMode,
    required this.expanded,
    required this.isWide,
    required this.onToggleExpanded,
    required this.onOrbTap,
    required this.onToggleWakeWord,
    required this.onToggleAutoSpeak,
    required this.onToggleFullBody,
    required this.onToggleRawMode,
    required this.onSelectMode,
    required this.onRunModeStarter,
  });

  /// Formats any status string into a crisp 2-6 word status for the Voice Orb HUD.
  static String formatShortStatus({
    required RobotState state,
    required String providerShortName,
    bool wakeWordEnabled = true,
    bool hasImage = false,
    String? customBanner,
  }) {
    if (customBanner != null && customBanner.trim().isNotEmpty) {
      final words = customBanner
          .replaceAll('•', ' ')
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      if (words.length >= 2 && words.length <= 6) {
        return words.join(' ');
      }
      if (words.length > 6) {
        return words.take(6).join(' ');
      }
    }

    return switch (state) {
      RobotState.listening =>
        wakeWordEnabled ? 'Listening for Jarvis wake-word' : 'Listening for your voice',
      RobotState.understanding => 'Understanding your command',
      RobotState.thinking => 'Thinking via $providerShortName',
      RobotState.speaking => 'Speaking voice reply',
      RobotState.executing => 'Executing phone action',
      RobotState.waitingApproval => 'Awaiting your confirmation',
      RobotState.success => 'Task completed cleanly',
      RobotState.error => 'Check AI key settings',
      RobotState.idle =>
        hasImage ? 'Image attached and ready' : 'Jarvis ready, Boss',
    };
  }

  @override
  State<JarvisVoiceOrbHud> createState() => _JarvisVoiceOrbHudState();
}

class _JarvisVoiceOrbHudState extends State<JarvisVoiceOrbHud>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbController;

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (widget.animationMode != AnimationMode.reducedMotion) {
      _orbController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant JarvisVoiceOrbHud oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animationMode != widget.animationMode) {
      if (widget.animationMode == AnimationMode.reducedMotion) {
        _orbController.stop();
      } else if (!_orbController.isAnimating) {
        _orbController.repeat();
      }
    }
  }

  @override
  void dispose() {
    _orbController.dispose();
    super.dispose();
  }

  Color get _accentColor => switch (widget.robotState) {
        RobotState.idle => BossColors.blueCore,
        RobotState.listening => BossColors.blueBright,
        RobotState.understanding => BossColors.blueCore,
        RobotState.thinking => BossColors.amberGlow,
        RobotState.speaking => BossColors.amberBright,
        RobotState.executing => BossColors.amberGlow,
        RobotState.waitingApproval => BossColors.amberGlow,
        RobotState.success => BossColors.blueCore,
        RobotState.error => BossColors.errorCoral,
      };

  Color get _secondaryAccent => switch (widget.robotState) {
        RobotState.thinking || RobotState.speaking => BossColors.blueCore,
        RobotState.error => BossColors.amberDeep,
        _ => BossColors.amberGlow,
      };

  @override
  Widget build(BuildContext context) {
    final reduced = widget.animationMode == AnimationMode.reducedMotion;
    final accent = _accentColor;

    return AntiGemGlassCard(
      blur: !widget.isWide,
      margin: widget.isWide
          ? const EdgeInsets.all(14)
          : const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: widget.expanded || widget.isWide ? 12 : 8,
      ),
      borderRadius: 20,
      surfaceColor: BossColors.surfaceGlass.withValues(alpha: 0.90),
      borderColor: accent.withValues(alpha: widget.busy || widget.robotState != RobotState.idle ? 0.55 : 0.30),
      glowColor: widget.robotState == RobotState.idle ? null : accent,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: widget.onOrbTap,
                  child: Tooltip(
                    message: 'Tap Orb to toggle Jarvis Mic',
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: AnimatedBuilder(
                        animation: _orbController,
                        builder: (_, __) {
                          final progress = reduced ? 0.25 : _orbController.value;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size.square(44),
                                painter: JarvisCorePainter(
                                  progress: progress,
                                  state: widget.robotState,
                                  primaryColor: accent,
                                  secondaryColor: _secondaryAccent,
                                  reducedMotion: reduced,
                                ),
                              ),
                              Icon(
                                widget.robotState == RobotState.listening
                                    ? Icons.mic
                                    : (widget.robotState == RobotState.speaking
                                        ? Icons.graphic_eq
                                        : Icons.blur_on),
                                size: 17,
                                color: BossColors.textPrimary,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: widget.isWide ? null : widget.onToggleExpanded,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AntiGemStatusDot(color: accent, size: 6.5),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  widget.statusText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: BossColors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: BossColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _HudIconAction(
                  tooltip: widget.wakeWordEnabled
                      ? 'Wake-word "Jarvis" ON'
                      : 'Wake-word OFF',
                  icon: widget.wakeWordEnabled
                      ? Icons.record_voice_over
                      : Icons.voice_over_off,
                  color: widget.wakeWordEnabled
                      ? BossColors.blueCore
                      : BossColors.textMuted,
                  onTap: widget.onToggleWakeWord,
                ),
                _HudIconAction(
                  tooltip: widget.autoSpeak
                      ? 'Voice Reply ON'
                      : 'Voice Reply Muted',
                  icon: widget.autoSpeak ? Icons.volume_up : Icons.volume_off,
                  color: widget.autoSpeak
                      ? BossColors.amberGlow
                      : BossColors.textMuted,
                  onTap: widget.onToggleAutoSpeak,
                ),
                if (!widget.isWide)
                  _HudIconAction(
                    key: const ValueKey('orb_hud_expand_btn'),
                    tooltip: widget.expanded
                        ? 'Collapse Jarvis Orb HUD'
                        : 'Expand Jarvis Orb HUD',
                    icon: widget.expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: BossColors.textPrimary,
                    onTap: widget.onToggleExpanded,
                  ),
              ],
            ),
            if (widget.expanded || widget.isWide) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: BossColors.borderSubtle),
              const SizedBox(height: 12),
              KettvanArmorRobot(
                state: widget.robotState,
                animationMode: widget.animationMode,
                glitterEnabled: widget.glitterEnabled,
                useVectorRobot: widget.useVectorRobot,
                fullBody: widget.fullBody,
                size: widget.isWide ? 196 : (widget.fullBody ? 168 : 132),
                onTap: widget.onOrbTap,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  AntiGemPill(
                    leading: const Icon(
                      Icons.accessibility_new,
                      size: 13,
                      color: BossColors.blueBright,
                    ),
                    label: widget.useVectorRobot
                        ? (widget.fullBody ? 'Compact Armor' : 'Expand Armor')
                        : (widget.fullBody ? 'Torso Sprite' : 'Full Body'),
                    onTap: widget.onToggleFullBody,
                  ),
                  AntiGemPill(
                    leading: Icon(
                      widget.rawMode ? Icons.code : Icons.auto_fix_high,
                      size: 13,
                      color: BossColors.amberBright,
                    ),
                    label: widget.rawMode ? 'Raw Text' : 'Clean View',
                    active: widget.rawMode,
                    accentColor: BossColors.amberGlow,
                    onTap: widget.onToggleRawMode,
                  ),
                  AntiGemPill(
                    leading: const Icon(
                      Icons.play_arrow_rounded,
                      size: 14,
                      color: BossColors.amberGlow,
                    ),
                    label: 'Run ${widget.activeMode.shortTag}',
                    active: true,
                    accentColor: BossColors.amberGlow,
                    onTap: widget.busy ? null : widget.onRunModeStarter,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: OpenJarvisMode.values.map((m) {
                    final selected = widget.activeMode == m;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: AntiGemPill(
                        label: m.label,
                        active: selected,
                        accentColor: BossColors.amberGlow,
                        onTap: () => widget.onSelectMode(m),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (widget.isWide) ...[
                const SizedBox(height: 10),
                Text(
                  widget.activeMode.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: BossColors.textMuted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _HudIconAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HudIconAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      padding: const EdgeInsets.all(6),
      icon: Icon(icon, size: 18, color: color),
      onPressed: onTap,
    );
  }
}
