import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Specular liquid-glass surface:
/// - Dark mode: smoked obsidian translucent glass with subtle 1px top-left
///   specular highlight rim and optional emerald ambient glow.
/// - Light mode: crisp pure-white frosted glass.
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
    this.emeraldGlow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final double? opacity;
  final Color? tint;
  final VoidCallback? onTap;
  final bool enableBlur;
  final bool emeraldGlow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final baseColor =
        tint ?? (isDark ? const Color(0xFF131815) : Colors.white);
    final fillAlpha = opacity ?? (isDark ? 0.78 : 0.88);
    final borderColor = emeraldGlow
        ? accent.withValues(alpha: isDark ? 0.42 : 0.35)
        : (isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.92));

    Widget content = Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(baseColor, Colors.white, 0.045)!
                      .withValues(alpha: (fillAlpha + 0.05).clamp(0.0, 1.0)),
                  baseColor.withValues(alpha: fillAlpha),
                ],
              )
            : null,
        color: isDark ? null : baseColor.withValues(alpha: fillAlpha),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 0.95),
        boxShadow: [
          BoxShadow(
            color: emeraldGlow
                ? accent.withValues(alpha: isDark ? 0.18 : 0.14)
                : (isDark ? Colors.black : const Color(0xFF4A628A)).withValues(
                    alpha: isDark ? 0.45 : 0.065,
                  ),
            blurRadius: emeraldGlow ? 26 : 20,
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

/// Curated procedural aesthetic wallpaper canvas.
/// `obsidianMatrix` delivers the deep pitch-black precision dot-matrix canvas
/// with atmospheric emerald subsurface glow from the Dark Luxury Glass Archive.
class ZutBackdropCanvas extends StatelessWidget {
  const ZutBackdropCanvas({
    super.key,
    required this.preset,
    required this.brightness,
    this.accentColor = const Color(0xFF22E57A),
  });

  final ZutBackdropPreset preset;
  final Brightness brightness;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final isDark = brightness == Brightness.dark;
    if (preset == ZutBackdropPreset.obsidianMatrix) {
      return CustomPaint(
        painter: _ObsidianDotMatrixPainter(
          accent: accentColor,
          lightVariant: !isDark,
        ),
      );
    }

    if (isDark && preset != ZutBackdropPreset.midnightMesh) {
      return CustomPaint(
        painter: _ObsidianDotMatrixPainter(
          accent: accentColor,
          lightVariant: false,
        ),
      );
    }

    return switch (preset) {
      ZutBackdropPreset.obsidianMatrix => CustomPaint(
        painter: _ObsidianDotMatrixPainter(
          accent: accentColor,
          lightVariant: !isDark,
        ),
      ),
      ZutBackdropPreset.purePearl => const ColoredBox(color: Color(0xFFF6F8FC)),
      ZutBackdropPreset.auroraBlue => CustomPaint(
        painter: _MeshBackdropPainter(
          base: const Color(0xFFF7FAFF),
          orb1: const Color(0xFFD6E9FF),
          orb2: const Color(0xFFE7DFFF),
          orb3: const Color(0xFFD9F7F4),
          grid: false,
        ),
      ),
      ZutBackdropPreset.sunsetPeach => CustomPaint(
        painter: _MeshBackdropPainter(
          base: const Color(0xFFFFFAF6),
          orb1: const Color(0xFFFFDEC8),
          orb2: const Color(0xFFFFD8E8),
          orb3: const Color(0xFFFFF0C8),
          grid: false,
        ),
      ),
      ZutBackdropPreset.mintMist => CustomPaint(
        painter: _MeshBackdropPainter(
          base: const Color(0xFFF6FCF9),
          orb1: const Color(0xFFCFF5E5),
          orb2: const Color(0xFFD6EEFF),
          orb3: const Color(0xFFEAF7D8),
          grid: false,
        ),
      ),
      ZutBackdropPreset.creamGrid => CustomPaint(
        painter: _MeshBackdropPainter(
          base: const Color(0xFFFCF9F2),
          orb1: const Color(0xFFFAEBD6),
          orb2: const Color(0xFFF4E9F6),
          orb3: const Color(0xFFFCEFD9),
          grid: true,
        ),
      ),
      ZutBackdropPreset.midnightMesh => CustomPaint(
        painter: isDark
            ? const _MeshBackdropPainter(
                base: Color(0xFF070A11),
                orb1: Color(0xFF153263),
                orb2: Color(0xFF2B184F),
                orb3: Color(0xFF0D383D),
                grid: false,
              )
            : const _MeshBackdropPainter(
                base: Color(0xFFF4F7FC),
                orb1: Color(0xFFD0E3FF),
                orb2: Color(0xFFE3D8FF),
                orb3: Color(0xFFCCF2EC),
                grid: false,
              ),
      ),
    };
  }
}

class _ObsidianDotMatrixPainter extends CustomPainter {
  const _ObsidianDotMatrixPainter({
    required this.accent,
    this.lightVariant = false,
  });

  final Color accent;
  final bool lightVariant;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Deep carbon-obsidian base (dark) or porcelain-alabaster silk (light)
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: lightVariant
              ? const [Color(0xFFF3F7F5), Color(0xFFEBF2EE), Color(0xFFF2F6F4)]
              : const [Color(0xFF060908), Color(0xFF040605), Color(0xFF070C09)],
        ).createShader(rect),
    );

    if (lightVariant) {
      // Soft translucent emerald-mint optical mist behind the 3D glass fan
      final heroGlow = Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.14),
            accent.withValues(alpha: 0.04),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.58, size.height * 0.25),
            radius: size.width * 0.72,
          ),
        );
      canvas.drawRect(rect, heroGlow);
    } else {
      // Subtle atmospheric emerald subsurface glow behind the 3D glass fan
      final heroGlow = Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.14),
            accent.withValues(alpha: 0.04),
            Colors.transparent,
          ],
          stops: const [0.0, 0.46, 1.0],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.56, size.height * 0.28),
            radius: size.width * 0.72,
          ),
        );
      canvas.drawRect(rect, heroGlow);

      // Faint deep emerald floor glow near bottom pocket
      final bottomGlow = Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.09),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.5, size.height * 0.82),
            radius: size.width * 0.68,
          ),
        );
      canvas.drawRect(rect, bottomGlow);
    }

    // Precision micro dot-matrix pattern
    final dotPaint = Paint()
      ..color = lightVariant
          ? const Color(0xFF153324).withValues(alpha: 0.11)
          : const Color(0xFF9ACBB0).withValues(alpha: 0.11);
    const step = 18.0;
    for (double y = 10; y < size.height; y += step) {
      for (double x = 10; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }

    // Edge vignette so outer edges melt cleanly into obsidian void
    if (!lightVariant) {
      final vignette = Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: [
            Colors.transparent,
            const Color(0xFF020303).withValues(alpha: 0.52),
          ],
          stops: const [0.55, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, vignette);
    }
  }

  @override
  bool shouldRepaint(covariant _ObsidianDotMatrixPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.lightVariant != lightVariant;
}

class _MeshBackdropPainter extends CustomPainter {
  const _MeshBackdropPainter({
    required this.base,
    required this.orb1,
    required this.orb2,
    required this.orb3,
    required this.grid,
  });

  final Color base;
  final Color orb1;
  final Color orb2;
  final Color orb3;
  final bool grid;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = base);

    void drawOrb(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.78), color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    drawOrb(Offset(size.width * 0.12, size.height * 0.06), size.width * 0.72, orb1);
    drawOrb(Offset(size.width * 0.92, size.height * 0.22), size.width * 0.65, orb2);
    drawOrb(Offset(size.width * 0.28, size.height * 0.88), size.width * 0.75, orb3);

    if (grid) {
      final gp = Paint()
        ..color = const Color(0xFF8C7A64).withValues(alpha: 0.09)
        ..strokeWidth = 0.8;
      const step = 22.0;
      for (double x = 0; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
      }
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MeshBackdropPainter oldDelegate) =>
      oldDelegate.base != base ||
      oldDelegate.orb1 != orb1 ||
      oldDelegate.grid != grid;
}
