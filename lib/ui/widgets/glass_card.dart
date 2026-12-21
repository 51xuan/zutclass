import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Translucent frosted-glass container blending soft Morandi minimalism with
/// subtle specular hairlines and gentle elevation.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.blur = 14,
    this.opacity,
    this.tint,
    this.onTap,
    this.enableBlur = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final double? opacity;
  final Color? tint;
  final VoidCallback? onTap;
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = tint ?? (isDark ? const Color(0xFF1D2329) : Colors.white);
    final fillAlpha = opacity ?? (isDark ? 0.68 : 0.78);
    final borderColor = (isDark ? Colors.white : Colors.white).withValues(
      alpha: isDark ? 0.11 : 0.68,
    );
    final outerLine = (isDark ? Colors.white : Colors.black).withValues(
      alpha: isDark ? 0.06 : 0.05,
    );

    Widget content = Container(
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: fillAlpha),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: isDark ? borderColor : outerLine,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.045),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
    );

    if (enableBlur && blur > 0) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: content,
        ),
      );
    }
    return content;
  }
}

/// Subtle ambient dual-orb background giving soft Sleepy/iOS depth without
/// overwhelming content readability.
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({
    super.key,
    required this.paper,
    required this.glowA,
    required this.glowB,
  });

  final Color paper;
  final Color glowA;
  final Color glowB;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paper,
        gradient: RadialGradient(
          center: const Alignment(-0.85, -0.9),
          radius: 1.35,
          colors: [glowA.withValues(alpha: 0.72), paper],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.95, 0.85),
            radius: 1.25,
            colors: [glowB.withValues(alpha: 0.6), Colors.transparent],
          ),
        ),
      ),
    );
  }
}
