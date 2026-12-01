import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/localization.dart';
import '../theme/boss_theme.dart';

class GlitterMote {
  final double xNorm;
  final double yNorm;
  final double radius;
  final double phaseOffset;
  final double speedFactor;
  final int colorIndex;
  final bool isStarGlint;

  const GlitterMote({
    required this.xNorm,
    required this.yNorm,
    required this.radius,
    required this.phaseOffset,
    required this.speedFactor,
    required this.colorIndex,
    required this.isStarGlint,
  });
}

class GlitterOverlay extends StatefulWidget {
  final bool enabled;
  final AnimationMode animationMode;
  final int particleCount;
  final double intensity;

  const GlitterOverlay({
    super.key,
    required this.enabled,
    required this.animationMode,
    this.particleCount = 30,
    this.intensity = 0.78,
  });

  @override
  State<GlitterOverlay> createState() => _GlitterOverlayState();
}

class _GlitterOverlayState extends State<GlitterOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<GlitterMote> _motes;

  @override
  void initState() {
    super.initState();
    _motes = _generateMotes(widget.particleCount);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant GlitterOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.particleCount != widget.particleCount) {
      _motes = _generateMotes(widget.particleCount);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static List<GlitterMote> _generateMotes(int count) {
    return List.generate(count, (i) {
      final s1 = ((i * 73 + 19) % 997) / 997.0;
      final s2 = ((i * 151 + 43) % 991) / 991.0;
      final s3 = ((i * 211 + 7) % 100) / 100.0;
      return GlitterMote(
        xNorm: s1,
        yNorm: s2,
        radius: 1.2 + (i % 4) * 0.55,
        phaseOffset: s3 * 2 * math.pi,
        speedFactor: 0.7 + (i % 5) * 0.25,
        colorIndex: i % 3,
        isStarGlint: i % 4 == 0,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || widget.animationMode == AnimationMode.reducedMotion) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => CustomPaint(
          painter: _GlitterPainter(
            motes: _motes,
            phase: _controller.value * 2 * math.pi,
            intensity: widget.intensity,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _GlitterPainter extends CustomPainter {
  final List<GlitterMote> motes;
  final double phase;
  final double intensity;

  const _GlitterPainter({
    required this.motes,
    required this.phase,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Strictly Amber + Deep Blue sci-fi palette (no green colors).
    const palette = [
      BossColors.amberBright,
      BossColors.blueCore,
      BossColors.blueBright,
    ];
    for (final m in motes) {
      final raw = 0.5 + 0.5 * math.sin(phase * m.speedFactor + m.phaseOffset);
      final alpha = (raw * raw * raw * intensity).clamp(0.0, 1.0);
      if (alpha <= 0.06) continue;
      final color = palette[m.colorIndex % palette.length];
      final center = Offset(m.xNorm * size.width, m.yNorm * size.height);
      final r = m.radius * (0.75 + 0.55 * alpha);

      if (m.isStarGlint) {
        final arm = r * 2.4;
        final inner = arm * 0.22;
        final path = Path()
          ..moveTo(center.dx, center.dy - arm)
          ..lineTo(center.dx + inner, center.dy - inner)
          ..lineTo(center.dx + arm, center.dy)
          ..lineTo(center.dx + inner, center.dy + inner)
          ..lineTo(center.dx, center.dy + arm)
          ..lineTo(center.dx - inner, center.dy + inner)
          ..lineTo(center.dx - arm, center.dy)
          ..lineTo(center.dx - inner, center.dy - inner)
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = color.withValues(alpha: alpha * 0.88),
        );
        canvas.drawCircle(
          center,
          r * 0.52,
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
      } else {
        canvas.drawCircle(
          center,
          r * 2.0,
          Paint()..color = color.withValues(alpha: alpha * 0.30),
        );
        canvas.drawCircle(
          center,
          r,
          Paint()..color = color.withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlitterPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.intensity != intensity;
}
