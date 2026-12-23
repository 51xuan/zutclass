import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Data model for a single folder leaf inside the 3D Liquid Glass Folder Fan.
class ArchiveFolderItem {
  const ArchiveFolderItem({
    required this.shortLabel,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.metricText,
    required this.metricSuffix,
    this.isToday = false,
  });

  final String shortLabel;
  final String title;
  final String subtitle;
  final int count;
  final String metricText;
  final String metricSuffix;
  final bool isToday;
}

/// Top obsidian header matching the minimalist luxury dark glass archive style:
/// monochrome geometric emblem + campus toggle + circular dark glass chips.
class ObsidianTopHeader extends StatelessWidget {
  const ObsidianTopHeader({
    super.key,
    required this.campusShort,
    required this.otherCampusShort,
    required this.onToggleCampus,
    required this.onOpenSearch,
    required this.onOpenWeather,
    required this.weatherLabel,
    required this.badgeCount,
    required this.onOpenNotifications,
  });

  final String campusShort;
  final String otherCampusShort;
  final VoidCallback onToggleCampus;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenWeather;
  final String weatherLabel;
  final int badgeCount;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      children: [
        // Monochrome circular geometric ZUT monogram badge
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFFF3F6F4) : const Color(0xFF101613),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CustomPaint(
            painter: _ZutMonogramPainter(
              ink: isDark ? const Color(0xFF0A0D0B) : Colors.white,
              dotColor: const Color(0xFFFF4D3D),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Subtle campus micro toggle ("龙湖 | 中原")
        GestureDetector(
          onTap: onToggleCampus,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  campusShort,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    letterSpacing: 0.4,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '|',
                    style: TextStyle(
                      fontSize: 11,
                      color: muted.withValues(alpha: 0.55),
                    ),
                  ),
                ),
                Text(
                  otherCampusShort,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: muted.withValues(alpha: 0.72),
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        // Clustered dark translucent utility pills
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF141916) : Colors.white)
                .withValues(alpha: isDark ? 0.84 : 0.85),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: isDark ? 0.11 : 0.07,
              ),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MiniCircleChip(
                onTap: onOpenWeather,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    weatherLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ink.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              _MiniCircleChip(
                onTap: onOpenSearch,
                size: 32,
                child: Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: ink.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Notification / pending tasks bell with crisp red badge
        GestureDetector(
          onTap: onOpenNotifications,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: (isDark ? const Color(0xFF151A17) : Colors.white)
                      .withValues(alpha: isDark ? 0.86 : 0.9),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: (isDark ? Colors.white : Colors.black).withValues(
                      alpha: isDark ? 0.13 : 0.08,
                    ),
                    width: 0.85,
                  ),
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 18,
                  color: ink.withValues(alpha: 0.9),
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF3B30),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isDark ? const Color(0xFF050706) : Colors.white,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniCircleChip extends StatelessWidget {
  const _MiniCircleChip({
    required this.onTap,
    required this.child,
    this.size,
  });

  final VoidCallback onTap;
  final Widget child;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: size ?? 32,
        width: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: (isDark ? const Color(0xFF1E2521) : const Color(0xFFF1F5F3))
              .withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(999),
        ),
        child: child,
      ),
    );
  }
}

class _ZutMonogramPainter extends CustomPainter {
  const _ZutMonogramPainter({required this.ink, required this.dotColor});
  final Color ink;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final barPaint = Paint()
      ..color = ink
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.0;
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    // Upper geometric bar
    canvas.drawLine(
      Offset(cx - 7.5, cy - 3.6),
      Offset(cx + 6.5, cy - 3.6),
      barPaint,
    );
    // Lower offset bar
    canvas.drawLine(
      Offset(cx - 3.5, cy + 3.6),
      Offset(cx + 4.5, cy + 3.6),
      barPaint,
    );
    // Signature micro crimson dot
    canvas.drawCircle(
      Offset(cx + 8.0, cy + 3.6),
      2.1,
      Paint()..color = dotColor,
    );
  }

  @override
  bool shouldRepaint(covariant _ZutMonogramPainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.dotColor != dotColor;
}

/// Floating obsidian capsule quick-action bar ("导出 | 查成绩 | + 导课表").
class ObsidianActionCapsuleBar extends StatelessWidget {
  const ObsidianActionCapsuleBar({
    super.key,
    required this.actions,
  });

  final List<({IconData icon, String label, VoidCallback onTap})> actions;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = Theme.of(context).colorScheme.onSurface;
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF0E1210) : Colors.white)
            .withValues(alpha: isDark ? 0.86 : 0.88),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.11 : 0.06,
          ),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: actions[i].onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 9.5,
                    ),
                    decoration: BoxDecoration(
                      gradient: isDark
                          ? LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF1D2320).withValues(alpha: 0.92),
                                const Color(0xFF141816).withValues(alpha: 0.92),
                              ],
                            )
                          : null,
                      color: isDark ? null : const Color(0xFFF3F7F5),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: (isDark ? Colors.white : accent).withValues(
                          alpha: isDark ? 0.09 : 0.14,
                        ),
                        width: 0.75,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          actions[i].icon,
                          size: 14,
                          color: i == actions.length - 1
                              ? accent
                              : ink.withValues(alpha: 0.82),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            actions[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: ink.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive 3D Curved-Arc Fan of Liquid Glass Folders + Floating Frosted HUD.
/// Drag horizontally or tap any glass folder to smoothly spin the 3D fan.
class GlassFolderArcCarousel extends StatefulWidget {
  const GlassFolderArcCarousel({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelectedChanged,
    required this.onOpenDetail,
  });

  final List<ArchiveFolderItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelectedChanged;
  final VoidCallback onOpenDetail;

  @override
  State<GlassFolderArcCarousel> createState() => _GlassFolderArcCarouselState();
}

class _GlassFolderArcCarouselState extends State<GlassFolderArcCarousel>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late double _position;
  double _animFrom = 0;
  double _animTo = 0;

  @override
  void initState() {
    super.initState();
    _position = widget.selectedIndex.toDouble();
    _animController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 380),
        )..addListener(() {
          final t = Curves.easeOutCubic.transform(_animController.value);
          setState(() {
            _position = lerpDouble(_animFrom, _animTo, t) ?? _animTo;
          });
        });
  }

  @override
  void didUpdateWidget(covariant GlassFolderArcCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex &&
        (_position - widget.selectedIndex).abs() > 0.02) {
      _animateTo(widget.selectedIndex.toDouble());
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    final clamped = target.clamp(0.0, (widget.items.length - 1).toDouble());
    _animFrom = _position;
    _animTo = clamped;
    _animController.forward(from: 0);
  }

  void _selectIndex(int index) {
    final clamped = index.clamp(0, widget.items.length - 1);
    _animateTo(clamped.toDouble());
    if (clamped != widget.selectedIndex) {
      widget.onSelectedChanged(clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeIdx = _position.round().clamp(0, widget.items.length - 1);
    final activeItem = widget.items[activeIdx];

    // Painter's algorithm sort: draw farthest folders first, active folder last.
    final drawOrder = List<int>.generate(widget.items.length, (i) => i)
      ..sort(
        (a, b) => (b - _position).abs().compareTo((a - _position).abs()),
      );

    return SizedBox(
      height: 236,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _animController.stop(),
        onHorizontalDragUpdate: (details) {
          setState(() {
            _position = (_position - details.delta.dx / 68.0).clamp(
              -0.35,
              widget.items.length - 0.65,
            );
          });
        },
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          var target = _position.round();
          if (v.abs() > 260) {
            target = v < 0 ? _position.ceil() : _position.floor();
          }
          _selectIndex(target);
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final centerX = width * 0.56;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Ambient emerald optical bloom behind active glass folder
                Positioned(
                  left: centerX - 110,
                  top: 22,
                  width: 220,
                  height: 190,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(alpha: isDark ? 0.34 : 0.22),
                            accent.withValues(alpha: isDark ? 0.10 : 0.05),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),

                // 3D Arc of Liquid Glass Folders
                for (final i in drawOrder)
                  _buildFolderLeaf(
                    context,
                    index: i,
                    item: widget.items[i],
                    centerX: centerX,
                    accent: accent,
                    isDark: isDark,
                  ),

                // Floating Frosted Glass HUD Card overlapping active emerald folder
                Positioned(
                  left: 6,
                  top: 12,
                  child: _FrostedHudOverlay(
                    item: activeItem,
                    accent: accent,
                    onTap: widget.onOpenDetail,
                  ),
                ),

                // Top-right circular expand glass chip
                Positioned(
                  right: 6,
                  top: 16,
                  child: GestureDetector(
                    onTap: widget.onOpenDetail,
                    child: ClipOval(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: (isDark
                                    ? const Color(0xFF141B17)
                                    : Colors.white)
                                .withValues(alpha: 0.78),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(
                                alpha: isDark ? 0.22 : 0.7,
                              ),
                              width: 0.9,
                            ),
                          ),
                          child: Icon(
                            Icons.open_in_full_rounded,
                            size: 14,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.88)
                                : const Color(0xFF122019),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom subtle arc indicator dots
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < widget.items.length; i++)
                        GestureDetector(
                          onTap: () => _selectIndex(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == activeIdx ? 18 : 5,
                            height: 4,
                            decoration: BoxDecoration(
                              color: i == activeIdx
                                  ? accent
                                  : (isDark
                                            ? Colors.white
                                            : const Color(0xFF15291E))
                                        .withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: i == activeIdx
                                  ? [
                                      BoxShadow(
                                        color: accent.withValues(alpha: 0.7),
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFolderLeaf(
    BuildContext context, {
    required int index,
    required ArchiveFolderItem item,
    required double centerX,
    required Color accent,
    required bool isDark,
  }) {
    final dx = index - _position;
    final absDx = dx.abs();
    final isFocused = absDx < 0.48;
    const cardW = 98.0;
    const cardH = 148.0;

    // Fan geometry: gentle curved arc with realistic 3D Y-rotation and depth fade
    final translateX = dx * 52.0;
    final translateY = 44.0 + absDx * absDx * 2.8 - (isFocused ? 8.0 : 0.0);
    final scale = (1.06 - absDx * 0.075).clamp(0.72, 1.08);
    final rotateY = (-0.52 + dx * 0.075).clamp(-0.78, -0.22);
    final rotateZ = (dx * 0.025 - 0.14).clamp(-0.24, -0.02);
    final opacity = (1.0 - absDx * 0.16).clamp(0.28, 1.0);

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0022)
      ..rotateY(rotateY)
      ..rotateZ(rotateZ);

    return Positioned(
      left: centerX + translateX - cardW * 0.5,
      top: translateY,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: GestureDetector(
              onTap: () => _selectIndex(index),
              child: SizedBox(
                width: cardW,
                height: cardH,
                child: CustomPaint(
                  painter: _GlassFolderLeafPainter(
                    isEmerald: isFocused,
                    accent: accent,
                    isDark: isDark,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 28, 12, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.count > 0
                                  ? Icons.layers_rounded
                                  : Icons.spa_outlined,
                              size: 15,
                              color: isFocused
                                  ? Colors.white
                                  : (isDark
                                        ? const Color(0xFF141A17)
                                        : const Color(0xFF1D2822)),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${item.count}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: isFocused
                                    ? Colors.white
                                    : (isDark
                                          ? const Color(0xFF141A17)
                                          : const Color(0xFF1D2822)),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          item.shortLabel,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: isFocused
                                ? Colors.white
                                : (isDark
                                      ? const Color(0xFF141A17)
                                      : const Color(0xFF1B241F)),
                          ),
                        ),
                        if (item.isToday)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'TODAY',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: isFocused
                                    ? Colors.white.withValues(alpha: 0.85)
                                    : accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassFolderLeafPainter extends CustomPainter {
  const _GlassFolderLeafPainter({
    required this.isEmerald,
    required this.accent,
    required this.isDark,
  });

  final bool isEmerald;
  final Color accent;
  final bool isDark;

  Path _folderPath(Size size) {
    final w = size.width;
    final h = size.height;
    const r = 14.0;
    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(w * 0.42, 0)
      ..cubicTo(w * 0.54, 0, w * 0.56, 13, w * 0.68, 13)
      ..lineTo(w - r, 13)
      ..quadraticBezierTo(w, 13, w, 13 + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _folderPath(size);
    final rect = Offset.zero & size;

    // 3D depth cast shadow
    canvas.drawShadow(
      path,
      isEmerald
          ? accent.withValues(alpha: isDark ? 0.65 : 0.42)
          : (isDark
                ? Colors.black
                : const Color(0xFF153022).withValues(alpha: 0.28)),
      isEmerald ? (isDark ? 18 : 12) : (isDark ? 10 : 6),
      true,
    );

    // Translucent glass body fill
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isEmerald
            ? [
                Color.lerp(accent, const Color(0xFF9BFFCA), 0.25)!
                    .withValues(alpha: 0.94),
                accent.withValues(alpha: 0.90),
                Color.lerp(accent, const Color(0xFF063D20), 0.62)!
                    .withValues(alpha: 0.95),
              ]
            : isDark
            ? [
                const Color(0xFFE7EFEA).withValues(alpha: 0.84),
                const Color(0xFFAAB5AF).withValues(alpha: 0.68),
                const Color(0xFF56615B).withValues(alpha: 0.58),
                const Color(0xFF2B332F).withValues(alpha: 0.72),
              ]
            : [
                const Color(0xFFFFFFFF).withValues(alpha: 0.94),
                const Color(0xFFE5EFEA).withValues(alpha: 0.88),
                const Color(0xFFC8DBD2).withValues(alpha: 0.84),
              ],
      ).createShader(rect);
    canvas.drawPath(path, bodyPaint);

    // Diagonal glass specular reflection sweep
    canvas.save();
    canvas.clipPath(path);
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-1.0, -0.7),
        end: const Alignment(0.6, 0.8),
        colors: [
          Colors.white.withValues(alpha: isEmerald ? 0.36 : 0.45),
          Colors.white.withValues(alpha: 0.05),
          Colors.transparent,
        ],
        stops: const [0.0, 0.38, 0.75],
      ).createShader(rect);
    canvas.drawRect(rect, sheenPaint);

    // Physical glass thickness bevel on leading left edge
    final spinePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isEmerald ? 0.85 : 0.78),
          Colors.white.withValues(alpha: isEmerald ? 0.35 : 0.22),
          Colors.white.withValues(alpha: 0.65),
        ],
      ).createShader(Rect.fromLTWH(0, 0, 4, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, 3.2, size.height), spinePaint);
    canvas.restore();

    // Specular edge rim stroke
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isEmerald ? 1.4 : 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isEmerald ? 0.85 : 0.68),
          (isEmerald ? accent : Colors.white).withValues(alpha: 0.20),
          Colors.white.withValues(alpha: isEmerald ? 0.45 : 0.32),
        ],
      ).createShader(rect);
    canvas.drawPath(path, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _GlassFolderLeafPainter oldDelegate) =>
      oldDelegate.isEmerald != isEmerald ||
      oldDelegate.accent != accent ||
      oldDelegate.isDark != isDark;
}

class _FrostedHudOverlay extends StatelessWidget {
  const _FrostedHudOverlay({
    required this.item,
    required this.accent,
    required this.onTap,
  });

  final ArchiveFolderItem item;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: 176,
            padding: const EdgeInsets.fromLTRB(15, 13, 14, 13),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        Colors.white.withValues(alpha: 0.16),
                        const Color(0xFF1A2620).withValues(alpha: 0.56),
                        accent.withValues(alpha: 0.24),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.82),
                        Colors.white.withValues(alpha: 0.62),
                        accent.withValues(alpha: 0.18),
                      ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.34)
                    : const Color(0xFF143524).withValues(alpha: 0.14),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : const Color(0xFF153826))
                      .withValues(alpha: isDark ? 0.38 : 0.10),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF101D17),
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: (isDark ? Colors.white : const Color(0xFF101D17))
                          .withValues(alpha: 0.72),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: (isDark ? Colors.white : const Color(0xFF101D17))
                        .withValues(alpha: 0.66),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.metricText,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w300,
                        height: 0.98,
                        letterSpacing: -1.0,
                        color: isDark ? Colors.white : const Color(0xFF0E1A14),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 2, bottom: 3),
                      child: Text(
                        item.metricSuffix,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                          color: (isDark
                                  ? Colors.white
                                  : const Color(0xFF0E1A14))
                              .withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Signature glowing emerald radar dot
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.92),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.72),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF05190E),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Curved-shoulder dark obsidian card with prismatic rim sheen,
/// 5-step glowing emerald progress pills, and a precision Vernier tick ruler.
class FolderTimelineCard extends StatelessWidget {
  const FolderTimelineCard({
    super.key,
    required this.sectionTitle,
    required this.sectionSubtitle,
    required this.headline,
    required this.dateMeta,
    required this.activePhaseLabel,
    required this.progress,
    required this.startLabel,
    required this.midLabel,
    required this.endLabel,
    required this.milestoneFractions,
    this.onTap,
  });

  final String sectionTitle;
  final String sectionSubtitle;
  final String headline;
  final String dateMeta;
  final String activePhaseLabel;
  final double progress;
  final String startLabel;
  final String midLabel;
  final String endLabel;
  final List<({double fraction, Color color})> milestoneFractions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _IridescentFolderCardPainter(isDark: isDark, accent: accent),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sectionTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: ink,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sectionSubtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: muted.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            color: ink,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          dateMeta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 14,
                    height: 2,
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 5-Step Obsidian & Glowing Emerald Phase Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _PhaseStepPill(label: '开始', isDark: isDark),
                  _PhaseIconDot(icon: Icons.wb_twilight_rounded, isDark: isDark),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 6.5,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color.lerp(accent, const Color(0xFF7BFFC0), 0.25)!,
                          accent,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.52),
                          blurRadius: 16,
                          spreadRadius: 0.5,
                        ),
                      ],
                    ),
                    child: Text(
                      activePhaseLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? const Color(0xFF041A0D) : Colors.white,
                      ),
                    ),
                  ),
                  _PhaseIconDot(icon: Icons.schedule_rounded, isDark: isDark),
                  _PhaseStepPill(label: '结束', isDark: isDark),
                ],
              ),
              const SizedBox(height: 16),
              // Precision Vernier / Caliper Tick-Mark Ruler
              SizedBox(
                height: 34,
                width: double.infinity,
                child: CustomPaint(
                  painter: _VernierRulerPainter(
                    progress: progress.clamp(0.0, 1.0),
                    accent: accent,
                    isDark: isDark,
                    milestones: milestoneFractions,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    startLabel,
                    style: TextStyle(fontSize: 10.5, color: muted),
                  ),
                  Text(
                    midLabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: ink.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    endLabel,
                    style: TextStyle(fontSize: 10.5, color: muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhaseStepPill extends StatelessWidget {
  const _PhaseStepPill({required this.label, required this.isDark});
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF202522) : const Color(0xFFEDF2EF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.08 : 0.06,
          ),
          width: 0.75,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: (isDark ? Colors.white : const Color(0xFF122019))
              .withValues(alpha: 0.78),
        ),
      ),
    );
  }
}

class _PhaseIconDot extends StatelessWidget {
  const _PhaseIconDot({required this.icon, required this.isDark});
  final IconData icon;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C211E) : const Color(0xFFEDF2EF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.08 : 0.05,
          ),
          width: 0.75,
        ),
      ),
      child: Icon(
        icon,
        size: 13.5,
        color: (isDark ? Colors.white : const Color(0xFF122019))
            .withValues(alpha: 0.55),
      ),
    );
  }
}

class _IridescentFolderCardPainter extends CustomPainter {
  const _IridescentFolderCardPainter({
    required this.isDark,
    required this.accent,
  });

  final bool isDark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const r = 24.0;
    final outerRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(r),
    );

    // Subtle dark glass outer shell (or porcelain folder backplate in light mode)
    canvas.drawRRect(
      outerRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF161A18), Color(0xFF0E1210), Color(0xFF151917)]
              : const [Color(0xFFE4EEE9), Color(0xFFDCE8E2), Color(0xFFEAF2EE)],
        ).createShader(Offset.zero & size),
    );

    // Inner curved folder shoulder silhouette (top-left raised tab sloping down)
    final folderPath = Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(w * 0.34, 0)
      ..cubicTo(w * 0.45, 0, w * 0.48, 22, w * 0.60, 22)
      ..lineTo(w - r, 22)
      ..quadraticBezierTo(w, 22, w, 22 + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();

    canvas.save();
    canvas.clipRRect(outerRect);

    // Subtle prismatic rim bleed inside dark glass (warm amber + emerald + cool cyan)
    if (isDark) {
      final prismLeft = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFD99A4E).withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.04, h * 0.48), radius: w * 0.45),
        );
      canvas.drawRect(Offset.zero & size, prismLeft);

      final prismRight = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF4CA8FF).withValues(alpha: 0.12),
            accent.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.96, h * 0.56), radius: w * 0.42),
        );
      canvas.drawRect(Offset.zero & size, prismRight);
    }

    // Inner elevated obsidian glass face below shoulder
    canvas.drawPath(
      folderPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  const Color(0xFF1C211E).withValues(alpha: 0.72),
                  const Color(0xFF141816).withValues(alpha: 0.94),
                ]
              : [
                  Colors.white.withValues(alpha: 0.95),
                  const Color(0xFFF6FAF8),
                ],
        ).createShader(Offset.zero & size),
    );

    // Crisp hairline specular shoulder line
    canvas.drawPath(
      folderPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..shader = LinearGradient(
          colors: isDark
              ? [
                  Colors.white.withValues(alpha: 0.22),
                  Colors.white.withValues(alpha: 0.07),
                  accent.withValues(alpha: 0.22),
                ]
              : [
                  Colors.white.withValues(alpha: 0.95),
                  const Color(0xFF153826).withValues(alpha: 0.12),
                  accent.withValues(alpha: 0.24),
                ],
        ).createShader(Offset.zero & size),
    );

    canvas.restore();

    // Outer 1px obsidian / porcelain rim
    canvas.drawRRect(
      outerRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..color = (isDark ? Colors.white : const Color(0xFF153826)).withValues(
          alpha: isDark ? 0.13 : 0.10,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _IridescentFolderCardPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.accent != accent;
}

class _VernierRulerPainter extends CustomPainter {
  const _VernierRulerPainter({
    required this.progress,
    required this.accent,
    required this.isDark,
    required this.milestones,
  });

  final double progress;
  final Color accent;
  final bool isDark;
  final List<({double fraction, Color color})> milestones;

  @override
  void paint(Canvas canvas, Size size) {
    const tickCount = 60;
    final baselineY = size.height - 2;
    final baseColor = isDark ? Colors.white : const Color(0xFF13221B);

    for (var i = 0; i <= tickCount; i++) {
      final frac = i / tickCount;
      final x = frac * size.width;
      final distToProgress = (frac - progress).abs();
      final isMajor = i % 10 == 0;
      final isMid = i % 5 == 0;
      final boost = distToProgress < 0.09
          ? (1.0 - distToProgress / 0.09) * 7.5
          : 0.0;
      final tickH = (isMajor ? 10.0 : (isMid ? 6.5 : 4.0)) + boost;
      final alpha = distToProgress < 0.09
          ? 0.92
          : (isMajor ? 0.45 : (isMid ? 0.28 : 0.16));

      canvas.drawLine(
        Offset(x, baselineY),
        Offset(x, baselineY - tickH),
        Paint()
          ..color = (distToProgress < 0.03 ? accent : baseColor).withValues(
            alpha: alpha,
          )
          ..strokeWidth = distToProgress < 0.03 ? 1.8 : 1.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // Glowing milestone dots floating cleanly above the ticks
    for (final m in milestones) {
      final x = m.fraction.clamp(0.02, 0.98) * size.width;
      const y = 7.0;
      canvas.drawCircle(
        Offset(x, y),
        6.5,
        Paint()..color = m.color.withValues(alpha: 0.24),
      );
      canvas.drawCircle(
        Offset(x, y),
        3.1,
        Paint()..color = m.color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VernierRulerPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.isDark != isDark ||
      oldDelegate.milestones.length != milestones.length;
}

/// Layered Emerald Liquid Glass Archive Pocket (matches Image 3 bottom green pocket):
/// 3 frosted glass index cards peeking behind a curved-shoulder luminous emerald glass pocket.
class EmeraldArchivePocketCard extends StatelessWidget {
  const EmeraldArchivePocketCard({
    super.key,
    required this.peekTabs,
    required this.title,
    required this.subtitle,
    required this.progressLabel,
    required this.statusTag,
    required this.progress,
    required this.body,
  });

  final List<({String label, String meta, VoidCallback onTap})> peekTabs;
  final String title;
  final String subtitle;
  final String progressLabel;
  final String statusTag;
  final double progress;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final deepEmerald = Color.lerp(accent, const Color(0xFF042212), 0.78)!;
    final midEmerald = Color.lerp(accent, const Color(0xFF0A4D2A), 0.45)!;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [deepEmerald, midEmerald],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: accent.withValues(alpha: 0.34),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Soft ambient emerald caustic glow inside top cavity
            Positioned(
              left: 30,
              top: -20,
              width: 240,
              height: 150,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        accent.withValues(alpha: 0.36),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Peeking layered translucent glass sub-cards tucked behind pocket
                SizedBox(
                  height: 76,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var i = 0; i < math.min(peekTabs.length, 3); i++)
                        Positioned(
                          left: 22.0 + i * 58.0,
                          top: 16.0 - (i == 2 ? 4.0 : 0.0),
                          width: i == 2 ? 172 : 122,
                          height: 82,
                          child: Transform.rotate(
                            angle: (i - 1) * 0.035,
                            child: GestureDetector(
                              onTap: peekTabs[i].onTap,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 10,
                                    sigmaY: 10,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      10,
                                      10,
                                      8,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white.withValues(
                                            alpha: 0.20 + i * 0.05,
                                          ),
                                          accent.withValues(
                                            alpha: 0.14 + i * 0.04,
                                          ),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.36,
                                        ),
                                        width: 0.9,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                peekTabs[i].label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            if (i == 2)
                                              const Icon(
                                                Icons.arrow_circle_right_rounded,
                                                size: 14,
                                                color: Colors.white,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          peekTabs[i].meta,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            color: Colors.white.withValues(
                                              alpha: 0.72,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Front curved-shoulder emerald liquid glass pocket
                CustomPaint(
                  painter: _EmeraldPocketShellPainter(accent: accent),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                progressLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Text(
                              statusTag,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Precision hairline white progress track with triangle pointer
                        SizedBox(
                          height: 12,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _PocketProgressTrackPainter(
                              progress: progress.clamp(0.0, 1.0),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        body,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmeraldPocketShellPainter extends CustomPainter {
  const _EmeraldPocketShellPainter({required this.accent});
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const r = 24.0;
    final path = Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(w * 0.30, 0)
      ..cubicTo(w * 0.42, 0, w * 0.45, 22, w * 0.57, 22)
      ..lineTo(w - r, 22)
      ..quadraticBezierTo(w, 22, w, 22 + r)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipPath(path);

    // Rich liquid emerald glass gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, const Color(0xFF199B58), 0.38)!
                .withValues(alpha: 0.92),
            Color.lerp(accent, const Color(0xFF0E7D44), 0.48)!
                .withValues(alpha: 0.96),
            Color.lerp(accent, const Color(0xFF0A6134), 0.55)!
                .withValues(alpha: 0.98),
          ],
        ).createShader(rect),
    );

    // Organic translucent liquid-glass caustic highlight blob
    canvas.drawCircle(
      Offset(w * 0.55, h * 0.34),
      w * 0.42,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF9BFFCA).withValues(alpha: 0.24),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(w * 0.55, h * 0.34), radius: w * 0.42),
        ),
    );

    canvas.restore();

    // Specular luminous shoulder edge stroke
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.topRight,
          colors: [
            Colors.white.withValues(alpha: 0.55),
            const Color(0xFF9BFFCA).withValues(alpha: 0.30),
            Colors.white.withValues(alpha: 0.14),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _EmeraldPocketShellPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _PocketProgressTrackPainter extends CustomPainter {
  const _PocketProgressTrackPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * 0.35;
    final splitX = (size.width * progress).clamp(8.0, size.width - 8.0);

    // Solid luminous white active segment
    canvas.drawLine(
      Offset(0, y),
      Offset(splitX, y),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // Fine dotted remainder ticks
    final tickPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.42)
      ..strokeWidth = 1.0;
    for (double x = splitX + 5; x < size.width; x += 4.5) {
      canvas.drawLine(Offset(x, y - 1.5), Offset(x, y + 1.5), tickPaint);
    }

    // Precision downward triangle pointer
    final tri = Path()
      ..moveTo(splitX - 3.5, y + 2)
      ..lineTo(splitX + 3.5, y + 2)
      ..lineTo(splitX, y + 7.5)
      ..close();
    canvas.drawPath(tri, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _PocketProgressTrackPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
