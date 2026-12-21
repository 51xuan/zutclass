import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Clean luminous frosted card (crisp pure white in light mode, rich dark slate
/// in dark mode — never muddy gray).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.blur = 12,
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
    final baseColor = tint ?? (isDark ? const Color(0xFF171D28) : Colors.white);
    final fillAlpha = opacity ?? (isDark ? 0.78 : 0.88);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.white.withValues(alpha: 0.92);

    Widget content = Container(
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: fillAlpha),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF4A628A)).withValues(
              alpha: isDark ? 0.28 : 0.065,
            ),
            blurRadius: 20,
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

/// Curated procedural aesthetic wallpaper canvas (clean luminous gradients &
/// stationery grid — zero dingy gray haze).
class ZutBackdropCanvas extends StatelessWidget {
  const ZutBackdropCanvas({
    super.key,
    required this.preset,
    required this.brightness,
  });

  final ZutBackdropPreset preset;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final isDark = brightness == Brightness.dark;
    if (isDark && preset != ZutBackdropPreset.midnightMesh) {
      return CustomPaint(
        painter: _MeshBackdropPainter(
          base: const Color(0xFF0B0F17),
          orb1: const Color(0xFF1D3564),
          orb2: const Color(0xFF281C4B),
          orb3: const Color(0xFF11383A),
          grid: false,
        ),
      );
    }

    return switch (preset) {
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
        painter: _MeshBackdropPainter(
          base: const Color(0xFF0B101B),
          orb1: const Color(0xFF1D3E78),
          orb2: const Color(0xFF3A1F66),
          orb3: const Color(0xFF124752),
          grid: false,
        ),
      ),
    };
  }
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
