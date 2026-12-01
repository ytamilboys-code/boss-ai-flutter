import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/boss_theme.dart';

class AntiGemGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? surfaceColor;
  final Color? borderColor;
  final Color? glowColor;
  final bool blur;
  final VoidCallback? onTap;

  const AntiGemGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 18,
    this.surfaceColor,
    this.borderColor,
    this.glowColor,
    this.blur = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final effectiveSurface =
        surfaceColor ?? BossColors.surfaceGlass.withValues(alpha: 0.88);
    final effectiveBorder = borderColor ?? BossColors.borderCrisp;

    Widget content = Container(
      decoration: BoxDecoration(
        color: effectiveSurface,
        borderRadius: radius,
        border: Border.all(color: effectiveBorder, width: 1),
        boxShadow: glowColor == null
            ? const [
                BoxShadow(
                  color: Color(0x38000000),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ]
            : [
                BoxShadow(
                  color: glowColor!.withValues(alpha: 0.16),
                  blurRadius: 18,
                  spreadRadius: 0.5,
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Padding(
                  padding: padding ?? const EdgeInsets.all(14),
                  child: child,
                ),
              )
            : Padding(
                padding: padding ?? const EdgeInsets.all(14),
                child: child,
              ),
      ),
    );

    if (blur) {
      content = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: content,
        ),
      );
    }

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }
    return content;
  }
}

class AntiGemPill extends StatelessWidget {
  final Widget? leading;
  final String label;
  final Widget? trailing;
  final bool active;
  final Color? accentColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double maxWidth;

  const AntiGemPill({
    super.key,
    this.leading,
    required this.label,
    this.trailing,
    this.active = false,
    this.accentColor,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.maxWidth = 175,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? BossColors.blueCore;
    final bg = active
        ? accent.withValues(alpha: 0.14)
        : BossColors.surfaceGlass.withValues(alpha: 0.92);
    final border = active
        ? accent.withValues(alpha: 0.55)
        : BossColors.borderCrisp;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? BossColors.textPrimary : BossColors.textPrimary,
                    fontSize: 11.5,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 4),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AntiGemStatusDot extends StatelessWidget {
  final Color color;
  final double size;

  const AntiGemStatusDot({
    super.key,
    required this.color,
    this.size = 7,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.75),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class AntiGemBottomSheetShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const AntiGemBottomSheetShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: BossColors.bgCanvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: BossColors.borderCrisp, width: 1),
          left: BorderSide(color: BossColors.borderCrisp, width: 1),
          right: BorderSide(color: BossColors.borderCrisp, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: BossColors.borderCrisp,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: BossColors.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: BossColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
