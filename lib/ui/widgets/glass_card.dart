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
/// Every preset provides tailored, multi-layered atmospheric gradients for both
/// Dark and Light modes with zero harsh patterns.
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
    return CustomPaint(
      painter: switch (preset) {
        ZutBackdropPreset.obsidianMatrix => _AtmosphericBackdropPainter(
          isDark: isDark,
          baseColors: isDark
              ? const [Color(0xFF040806), Color(0xFF07110D), Color(0xFF040706)]
              : const [Color(0xFFF4FAF7), Color(0xFFEAF4EF), Color(0xFFF6FBF8)],
          ribbonA: accentColor.withValues(alpha: isDark ? 0.22 : 0.16),
          ribbonB: (isDark ? const Color(0xFF0FA878) : const Color(0xFF7DE8BC))
              .withValues(alpha: isDark ? 0.16 : 0.20),
          orbTop: accentColor.withValues(alpha: isDark ? 0.24 : 0.18),
          orbMid: (isDark ? const Color(0xFF0D7A6E) : const Color(0xFFBEEFE4))
              .withValues(alpha: isDark ? 0.18 : 0.45),
          orbBottom: accentColor.withValues(alpha: isDark ? 0.13 : 0.12),
          texture: _BackdropTexture.softDots,
          textureColor: isDark
              ? const Color(0xFF9EE8C2).withValues(alpha: 0.06)
              : const Color(0xFF14422D).withValues(alpha: 0.055),
        ),
        ZutBackdropPreset.midnightMesh => _AtmosphericBackdropPainter(
          isDark: isDark,
          baseColors: isDark
              ? const [Color(0xFF050814), Color(0xFF0A0F24), Color(0xFF060914)]
              : const [Color(0xFFF2F5FD), Color(0xFFE9EFFC), Color(0xFFF6F5FE)],
          ribbonA: (isDark ? const Color(0xFF3E68FF) : const Color(0xFFAEC8FF))
              .withValues(alpha: isDark ? 0.26 : 0.42),
          ribbonB: (isDark ? const Color(0xFF8B4DFF) : const Color(0xFFD6C2FF))
              .withValues(alpha: isDark ? 0.22 : 0.36),
          orbTop: (isDark ? const Color(0xFF2855C9) : const Color(0xFFC2DAFF))
              .withValues(alpha: isDark ? 0.34 : 0.62),
          orbMid: (isDark ? const Color(0xFF6B35C7) : const Color(0xFFDFD0FF))
              .withValues(alpha: isDark ? 0.26 : 0.56),
          orbBottom: (isDark ? const Color(0xFF107A82) : const Color(0xFFC0F0EA))
              .withValues(alpha: isDark ? 0.24 : 0.52),
          texture: _BackdropTexture.none,
        ),
        ZutBackdropPreset.auroraBlue => _AtmosphericBackdropPainter(
          isDark: isDark,
          baseColors: isDark
              ? const [Color(0xFF030B12), Color(0xFF061621), Color(0xFF040C14)]
              : const [Color(0xFFF2F8FF), Color(0xFFE7F3FF), Color(0xFFF2FCFA)],
          ribbonA: (isDark ? const Color(0xFF18B8D4) : const Color(0xFF9EE5F7))
              .withValues(alpha: isDark ? 0.25 : 0.45),
          ribbonB: (isDark ? const Color(0xFF2978F0) : const Color(0xFFB3D5FF))
              .withValues(alpha: isDark ? 0.22 : 0.42),
          orbTop: (isDark ? const Color(0xFF1D8CE0) : const Color(0xFFBCE0FF))
              .withValues(alpha: isDark ? 0.30 : 0.68),
          orbMid: (isDark ? const Color(0xFF12A89D) : const Color(0xFFBDF2EC))
              .withValues(alpha: isDark ? 0.24 : 0.56),
          orbBottom: (isDark ? const Color(0xFF2F4DA8) : const Color(0xFFD5E2FF))
              .withValues(alpha: isDark ? 0.22 : 0.50),
          texture: _BackdropTexture.arcs,
          textureColor: isDark
              ? const Color(0xFF9CE8FF).withValues(alpha: 0.06)
              : const Color(0xFF1C65A6).withValues(alpha: 0.05),
        ),
        ZutBackdropPreset.mintMist => _AtmosphericBackdropPainter(
          isDark: isDark,
          baseColors: isDark
              ? const [Color(0xFF040D0B), Color(0xFF081A16), Color(0xFF050D0C)]
              : const [Color(0xFFF2FAF7), Color(0xFFE8F6F1), Color(0xFFF7FBF6)],
          ribbonA: (isDark ? const Color(0xFF2AD4A5) : const Color(0xFF9CECD2))
              .withValues(alpha: isDark ? 0.22 : 0.46),
          ribbonB: (isDark ? const Color(0xFF4CA8D8) : const Color(0xFFBDE6FA))
              .withValues(alpha: isDark ? 0.16 : 0.38),
          orbTop: (isDark ? const Color(0xFF1E9E79) : const Color(0xFFBDF2DF))
              .withValues(alpha: isDark ? 0.28 : 0.65),
          orbMid: (isDark ? const Color(0xFF297B8C) : const Color(0xFFC5EBFA))
              .withValues(alpha: isDark ? 0.22 : 0.55),
          orbBottom: (isDark ? const Color(0xFF4A8C5E) : const Color(0xFFDDF5C8))
              .withValues(alpha: isDark ? 0.18 : 0.54),
          texture: _BackdropTexture.none,
        ),
        ZutBackdropPreset.sunsetPeach => _AtmosphericBackdropPainter(
          isDark: isDark,
          baseColors: isDark
              ? const [Color(0xFF12080A), Color(0xFF1C0E10), Color(0xFF0D0709)]
              : const [Color(0xFFFFF8F3), Color(0xFFFFF0E7), Color(0xFFFFF4F6)],
          ribbonA: (isDark ? const Color(0xFFE8734A) : const Color(0xFFFFC9A8))
              .withValues(alpha: isDark ? 0.26 : 0.52),
          ribbonB: (isDark ? const Color(0xFFD94A82) : const Color(0xFFFFC4DC))
              .withValues(alpha: isDark ? 0.20 : 0.42),
          orbTop: (isDark ? const Color(0xFFD96B38) : const Color(0xFFFFD4B8))
              .withValues(alpha: isDark ? 0.30 : 0.68),
          orbMid: (isDark ? const Color(0xFFA83265) : const Color(0xFFFFCEE1))
              .withValues(alpha: isDark ? 0.24 : 0.58),
          orbBottom: (isDark ? const Color(0xFFC28E36) : const Color(0xFFFFEAB8))
              .withValues(alpha: isDark ? 0.20 : 0.56),
          texture: _BackdropTexture.none,
        ),
        ZutBackdropPreset.creamGrid => _AtmosphericBackdropPainter(
          isDark: isDark,
          baseColors: isDark
              ? const [Color(0xFF0E0C0A), Color(0xFF15120E), Color(0xFF0C0A08)]
              : const [Color(0xFFFBF7F0), Color(0xFFF6EFE3), Color(0xFFFAF6EE)],
          ribbonA: (isDark ? const Color(0xFFD4A259) : const Color(0xFFF5DFBE))
              .withValues(alpha: isDark ? 0.16 : 0.48),
          ribbonB: (isDark ? const Color(0xFF9C7B5C) : const Color(0xFFEEDCF2))
              .withValues(alpha: isDark ? 0.12 : 0.34),
          orbTop: (isDark ? const Color(0xFFB58643) : const Color(0xFFF8E4C4))
              .withValues(alpha: isDark ? 0.20 : 0.64),
          orbMid: (isDark ? const Color(0xFF6E5340) : const Color(0xFFF2E2F5))
              .withValues(alpha: isDark ? 0.15 : 0.45),
          orbBottom: (isDark ? const Color(0xFF8C6E42) : const Color(0xFFFAE9C8))
              .withValues(alpha: isDark ? 0.14 : 0.55),
          texture: _BackdropTexture.fineGrid,
          textureColor: isDark
              ? const Color(0xFFE6CEAA).withValues(alpha: 0.045)
              : const Color(0xFF8C7355).withValues(alpha: 0.055),
        ),
        ZutBackdropPreset.purePearl => _AtmosphericBackdropPainter(
          isDark: isDark,
          baseColors: isDark
              ? const [Color(0xFF07090B), Color(0xFF0B0E11), Color(0xFF06080A)]
              : const [Color(0xFFF8FAFC), Color(0xFFF1F5F9), Color(0xFFF8FAFC)],
          ribbonA: (isDark ? Colors.white : const Color(0xFFDCE6F2))
              .withValues(alpha: isDark ? 0.04 : 0.45),
          ribbonB: accentColor.withValues(alpha: isDark ? 0.05 : 0.04),
          orbTop: (isDark ? Colors.white : Colors.white)
              .withValues(alpha: isDark ? 0.045 : 0.72),
          orbMid: (isDark ? const Color(0xFF5A6B7C) : const Color(0xFFE1EAF4))
              .withValues(alpha: isDark ? 0.07 : 0.42),
          orbBottom: accentColor.withValues(alpha: isDark ? 0.04 : 0.04),
          texture: _BackdropTexture.none,
        ),
      },
    );
  }
}

enum _BackdropTexture { none, softDots, fineGrid, arcs }

class _AtmosphericBackdropPainter extends CustomPainter {
  const _AtmosphericBackdropPainter({
    required this.isDark,
    required this.baseColors,
    required this.ribbonA,
    required this.ribbonB,
    required this.orbTop,
    required this.orbMid,
    required this.orbBottom,
    required this.texture,
    this.textureColor = const Color(0x00000000),
  });

  final bool isDark;
  final List<Color> baseColors;
  final Color ribbonA;
  final Color ribbonB;
  final Color orbTop;
  final Color orbMid;
  final Color orbBottom;
  final _BackdropTexture texture;
  final Color textureColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Silky vertical base wash
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: baseColors,
        ).createShader(rect),
    );

    // 2. Soft diagonal silk aurora ribbon
    final ribbonPath = Path()
      ..moveTo(-size.width * 0.15, size.height * 0.24)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.08,
        size.width * 1.15,
        size.height * 0.30,
      )
      ..lineTo(size.width * 1.15, size.height * 0.56)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.38,
        -size.width * 0.15,
        size.height * 0.50,
      )
      ..close();
    canvas.drawPath(
      ribbonPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ribbonA,
            ribbonB,
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          (size.shortestSide * 0.14).clamp(12.0, 56.0),
        ),
    );

    // 3. Asymmetric volumetric radial light pools
    void drawOrb(Offset center, double radius, Color color) {
      if (color.a <= 0.001) return;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color,
            color.withValues(alpha: color.a * 0.32),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    drawOrb(
      Offset(size.width * 0.78, size.height * 0.12),
      size.width * 0.85,
      orbTop,
    );
    drawOrb(
      Offset(size.width * 0.14, size.height * 0.38),
      size.width * 0.72,
      orbMid,
    );
    drawOrb(
      Offset(size.width * 0.56, size.height * 0.88),
      size.width * 0.82,
      orbBottom,
    );

    // 4. Optional whisper-subtle surface detail
    switch (texture) {
      case _BackdropTexture.none:
        break;
      case _BackdropTexture.softDots:
        final step = (size.shortestSide / 20).clamp(12.0, 22.0);
        final cx = size.width * 0.52;
        final cy = size.height * 0.30;
        final maxDist = size.longestSide * 0.62;
        final paint = Paint();
        for (double y = step * 0.5; y < size.height; y += step) {
          for (double x = step * 0.5; x < size.width; x += step) {
            final dx = x - cx;
            final dy = y - cy;
            final dist = (dx * dx + dy * dy);
            final falloff = (1.0 - dist / (maxDist * maxDist)).clamp(0.18, 1.0);
            paint.color = textureColor.withValues(
              alpha: textureColor.a * falloff,
            );
            canvas.drawCircle(Offset(x, y), 0.85, paint);
          }
        }
      case _BackdropTexture.fineGrid:
        final gp = Paint()
          ..color = textureColor
          ..strokeWidth = 0.75;
        final step = (size.shortestSide / 15).clamp(14.0, 26.0);
        for (double x = 0; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
        }
        for (double y = 0; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
        }
      case _BackdropTexture.arcs:
        final ap = Paint()
          ..color = textureColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        final origin = Offset(size.width * 0.88, size.height * 0.08);
        for (var i = 1; i <= 4; i++) {
          canvas.drawCircle(origin, size.width * (0.24 * i), ap);
        }
    }

    // 5. Gentle dark-mode edge vignette for depth
    if (isDark) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            radius: 1.05,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.36),
            ],
            stops: const [0.58, 1.0],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AtmosphericBackdropPainter old) =>
      old.isDark != isDark ||
      old.ribbonA != ribbonA ||
      old.orbTop != orbTop ||
      old.texture != texture ||
      old.textureColor != textureColor;
}
