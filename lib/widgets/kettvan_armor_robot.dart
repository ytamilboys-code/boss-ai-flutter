import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/localization.dart';
import '../theme/boss_theme.dart';
import 'glitter_overlay.dart';

class KettvanArmorRobot extends StatefulWidget {
  final RobotState state;
  final AnimationMode animationMode;
  final bool glitterEnabled;
  final bool fullBody;
  final bool useVectorRobot;
  final double size;
  final VoidCallback? onTap;

  const KettvanArmorRobot({
    super.key,
    required this.state,
    this.animationMode = AnimationMode.cinematic,
    this.glitterEnabled = true,
    this.fullBody = false,
    this.useVectorRobot = true,
    this.size = 188,
    this.onTap,
  });

  @override
  State<KettvanArmorRobot> createState() => _KettvanArmorRobotState();
}

class _KettvanArmorRobotState extends State<KettvanArmorRobot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _primaryAccent => switch (widget.state) {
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

  Color get _secondaryAccent => switch (widget.state) {
        RobotState.thinking || RobotState.speaking => BossColors.blueCore,
        RobotState.error => BossColors.amberDeep,
        _ => BossColors.amberGlow,
      };

  @override
  Widget build(BuildContext context) {
    final reduced = widget.animationMode == AnimationMode.reducedMotion;
    final asset = widget.fullBody
        ? 'assets/images/kettvan_robot_full.png'
        : 'assets/images/kettvan_robot_torso.png';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (_, __) {
                    final progress = reduced ? 0.25 : _controller.value;
                    final phase = progress * 2 * math.pi;
                    final bob = reduced
                        ? 0.0
                        : math.sin(phase) * (widget.fullBody ? 5.5 : 3.5);
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: Size.square(widget.size),
                          painter: JarvisCorePainter(
                            progress: progress,
                            state: widget.state,
                            primaryColor: _primaryAccent,
                            secondaryColor: _secondaryAccent,
                            reducedMotion: reduced,
                          ),
                        ),
                        Transform.translate(
                          offset: Offset(0, bob),
                          child: widget.useVectorRobot
                              ? CustomPaint(
                                  size: Size.square(widget.size * 0.72),
                                  painter: KettvanRobotPainter(
                                    progress: progress,
                                    state: widget.state,
                                    primaryColor: _primaryAccent,
                                    secondaryColor: _secondaryAccent,
                                  ),
                                )
                              : Image.asset(
                                  asset,
                                  fit: BoxFit.contain,
                                  width: widget.size * 0.78,
                                  height: widget.size * 0.78,
                                ),
                        ),
                      ],
                    );
                  },
                ),
                GlitterOverlay(
                  enabled: widget.glitterEnabled,
                  animationMode: widget.animationMode,
                  particleCount: widget.fullBody ? 22 : 14,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: _primaryAccent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(50),
            border: Border.all(
              color: _primaryAccent.withValues(alpha: 0.55),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _primaryAccent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _primaryAccent.withValues(alpha: 0.8),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.state.badge,
                style: TextStyle(
                  color: _primaryAccent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pulsing circular Jarvis AI Core with glowing Amber (#FFB300) and Deep Blue (#29B6F6) rings.
class JarvisCorePainter extends CustomPainter {
  final double progress;
  final RobotState state;
  final Color primaryColor;
  final Color secondaryColor;
  final bool reducedMotion;

  const JarvisCorePainter({
    required this.progress,
    required this.state,
    required this.primaryColor,
    required this.secondaryColor,
    this.reducedMotion = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final phase = progress * 2 * math.pi;

    final pulseAmp = switch (state) {
      RobotState.speaking => 0.10 * math.sin(phase * 4).abs(),
      RobotState.listening => 0.08 * (0.5 + 0.5 * math.sin(phase * 3)),
      RobotState.thinking => 0.06 * (0.5 + 0.5 * math.sin(phase * 2)),
      _ => 0.03 * (0.5 + 0.5 * math.sin(phase)),
    };

    // Ambient radial backdrop glow
    final bgGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          primaryColor.withValues(alpha: 0.24 + pulseAmp),
          secondaryColor.withValues(alpha: 0.10),
          Colors.transparent,
        ],
        stops: const [0.15, 0.62, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, bgGlow);

    // Outer dashed HUD ring
    final outerRadius = radius * (0.90 + pulseAmp * 0.4);
    final outerPaint = Paint()
      ..color = secondaryColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    const tickCount = 36;
    final rotOffset = reducedMotion
        ? 0.0
        : phase * (state == RobotState.thinking ? 1.5 : 0.35);
    for (var i = 0; i < tickCount; i++) {
      final angle = rotOffset + (i * 2 * math.pi / tickCount);
      final inner = i % 3 == 0 ? outerRadius - 7 : outerRadius - 3.5;
      final p1 = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerRadius,
        center.dy + math.sin(angle) * outerRadius,
      );
      canvas.drawLine(p1, p2, outerPaint);
    }

    // Rotating segmented arcs
    final arcRadius = radius * 0.79;
    final arcPaint1 = Paint()
      ..color = primaryColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.0;
    final spin1 = reducedMotion
        ? 0.0
        : phase * (state == RobotState.thinking ? 2.0 : 0.6);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: arcRadius),
        spin1 + i * (2 * math.pi / 3),
        math.pi * 0.38,
        false,
        arcPaint1,
      );
    }

    // Counter-rotating secondary arc ring
    final innerArcRadius = radius * 0.70;
    final arcPaint2 = Paint()
      ..color = secondaryColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0;
    final spin2 = reducedMotion ? 0.0 : -phase * 0.85;
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerArcRadius),
        spin2 + i * (math.pi / 2),
        math.pi * 0.24,
        false,
        arcPaint2,
      );
    }

    // State-specific active audio / radar ring
    if (state == RobotState.speaking || state == RobotState.listening) {
      const bars = 24;
      final barBase = radius * 0.83;
      final barPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.9)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < bars; i++) {
        final angle = i * (2 * math.pi / bars);
        final wave = reducedMotion
            ? 4.0
            : (2.0 +
                7.5 *
                    (0.5 +
                        0.5 *
                            math.sin(
                              phase * (state == RobotState.speaking ? 5 : 3) +
                                  i * 0.9,
                            )));
        final p1 = Offset(
          center.dx + math.cos(angle) * barBase,
          center.dy + math.sin(angle) * barBase,
        );
        final p2 = Offset(
          center.dx + math.cos(angle) * (barBase + wave),
          center.dy + math.sin(angle) * (barBase + wave),
        );
        canvas.drawLine(p1, p2, barPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant JarvisCorePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.state != state ||
      oldDelegate.primaryColor != primaryColor;
}

/// CustomPainter rendering the armored KETTVAN robot silhouette + glowing arc core.
class KettvanRobotPainter extends CustomPainter {
  final double progress;
  final RobotState state;
  final Color primaryColor;
  final Color secondaryColor;

  const KettvanRobotPainter({
    required this.progress,
    required this.state,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final phase = progress * 2 * math.pi;

    // Shoulder pauldrons & armored torso
    final torsoPath = Path()
      ..moveTo(cx - w * 0.36, h * 0.86)
      ..lineTo(cx - w * 0.42, h * 0.65)
      ..lineTo(cx - w * 0.24, h * 0.56)
      ..lineTo(cx + w * 0.24, h * 0.56)
      ..lineTo(cx + w * 0.42, h * 0.65)
      ..lineTo(cx + w * 0.36, h * 0.86)
      ..close();

    final armorFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1A2D4A),
          Color(0xFF0A1426),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.55, w, h * 0.35));

    final armorStroke = Paint()
      ..color = primaryColor.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawPath(torsoPath, armorFill);
    canvas.drawPath(torsoPath, armorStroke);

    // Shoulder amber trim accents
    final trimPaint = Paint()
      ..color = secondaryColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - w * 0.37, h * 0.68),
      Offset(cx - w * 0.22, h * 0.61),
      trimPaint,
    );
    canvas.drawLine(
      Offset(cx + w * 0.37, h * 0.68),
      Offset(cx + w * 0.22, h * 0.61),
      trimPaint,
    );

    // Chest Arc Reactor Core
    final coreCenter = Offset(cx, h * 0.72);
    final corePulse = state == RobotState.speaking
        ? 1.0 + 0.18 * math.sin(phase * 6).abs()
        : 1.0 + 0.08 * math.sin(phase * 2);
    final coreRadius = w * 0.085 * corePulse;

    canvas.drawCircle(
      coreCenter,
      coreRadius * 1.7,
      Paint()..color = primaryColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      coreCenter,
      coreRadius,
      Paint()..color = primaryColor,
    );
    canvas.drawCircle(
      coreCenter,
      coreRadius * 0.45,
      Paint()..color = Colors.white,
    );

    // Neck connector
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, h * 0.53),
        width: w * 0.16,
        height: h * 0.07,
      ),
      Paint()..color = const Color(0xFF0E1D33),
    );

    // Armored Helmet
    final helmetPath = Path()
      ..moveTo(cx, h * 0.14)
      ..lineTo(cx + w * 0.19, h * 0.20)
      ..lineTo(cx + w * 0.23, h * 0.36)
      ..lineTo(cx + w * 0.16, h * 0.50)
      ..lineTo(cx - w * 0.16, h * 0.50)
      ..lineTo(cx - w * 0.23, h * 0.36)
      ..lineTo(cx - w * 0.19, h * 0.20)
      ..close();

    final helmetFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF223B5E),
          Color(0xFF0D1A2F),
        ],
      ).createShader(Rect.fromLTWH(cx - w * 0.25, h * 0.14, w * 0.5, h * 0.36));

    canvas.drawPath(helmetPath, helmetFill);
    canvas.drawPath(helmetPath, armorStroke);

    // Ear comms fins
    final finPaint = Paint()..color = secondaryColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.265, h * 0.29, w * 0.04, h * 0.12),
        const Radius.circular(3),
      ),
      finPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + w * 0.225, h * 0.29, w * 0.04, h * 0.12),
        const Radius.circular(3),
      ),
      finPaint,
    );

    // Forehead Crest Gem
    canvas.drawCircle(
      Offset(cx, h * 0.22),
      w * 0.025,
      Paint()..color = secondaryColor,
    );

    // Visor Eyes (animate brightness/scan per RobotState)
    final eyeY = h * 0.34;
    final eyeGlow = Paint()
      ..color = primaryColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    final eyeSolid = Paint()..color = Colors.white.withValues(alpha: 0.92);

    if (state == RobotState.thinking) {
      // Scanning visor bar when thinking
      final scanX = cx + math.sin(phase * 3) * (w * 0.10);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, eyeY),
            width: w * 0.28,
            height: h * 0.045,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFF060E1C),
      );
      canvas.drawCircle(Offset(scanX, eyeY), w * 0.035, eyeGlow);
      canvas.drawCircle(Offset(scanX, eyeY), w * 0.02, eyeSolid);
    } else {
      final leftEye = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx - w * 0.085, eyeY),
          width: w * 0.095,
          height: state == RobotState.listening ? h * 0.048 : h * 0.034,
        ),
        const Radius.circular(3),
      );
      final rightEye = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + w * 0.085, eyeY),
          width: w * 0.095,
          height: state == RobotState.listening ? h * 0.048 : h * 0.034,
        ),
        const Radius.circular(3),
      );
      canvas.drawRRect(leftEye, eyeGlow);
      canvas.drawRRect(rightEye, eyeGlow);
      canvas.drawRRect(leftEye, eyeSolid);
      canvas.drawRRect(rightEye, eyeSolid);
    }

    // Jaw Voice Modulator Bars (animate when speaking or listening)
    final mouthY = h * 0.43;
    final barPaint = Paint()
      ..color = state == RobotState.speaking ? secondaryColor : primaryColor
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = -2; i <= 2; i++) {
      final amp = state == RobotState.speaking
          ? (0.014 + 0.022 * math.sin(phase * 7 + i * 1.1).abs())
          : (state == RobotState.listening
              ? (0.010 + 0.012 * math.sin(phase * 4 + i).abs())
              : 0.008);
      final bx = cx + i * (w * 0.032);
      canvas.drawLine(
        Offset(bx, mouthY - h * amp),
        Offset(bx, mouthY + h * amp),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant KettvanRobotPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.state != state ||
      oldDelegate.primaryColor != primaryColor;
}
