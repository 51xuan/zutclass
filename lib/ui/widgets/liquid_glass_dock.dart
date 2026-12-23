import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

enum DockIconKind { archive, schedule, study, campus, settings }

class LiquidDockItem {
  const LiquidDockItem({
    required this.label,
    required this.kind,
  });

  final String label;
  final DockIconKind kind;
}

/// Hybrid flagship bottom dock combining:
/// 1. **Reeden / iOS 26 Liquid Glass gliding & draggable magnifying droplet**:
///    - Tap OR drag horizontally along the dock bar;
///    - While gliding or dragging, a crystal-clear liquid glass lens inflates
///      beyond the dock height, sweeps across tabs with true `SpringSimulation`
///      physics, and optically magnifies the icons & labels passing beneath it;
///    - On settle, it smoothly deflates back into a calm frosted pill.
/// 2. **HeyBox-style contextual morphing icons**:
///    - Unselected tabs display clean minimalist geometric outlines;
///    - Selecting a tab morphs its vector icon with a bespoke elastic motion
///      tailored to that page (fanning archive folder, schedule blocks, flapping
///      book + star, spinning compass needle, sliding toggle knobs).
class LiquidGlassDock extends StatefulWidget {
  const LiquidGlassDock({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.useBlur,
    required this.onSelect,
  });

  final List<LiquidDockItem> items;
  final int selectedIndex;
  final bool useBlur;
  final ValueChanged<int> onSelect;

  @override
  State<LiquidGlassDock> createState() => _LiquidGlassDockState();
}

class _LiquidGlassDockState extends State<LiquidGlassDock>
    with TickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 245.0,
    damping: 18.5,
  );

  late final AnimationController _pillCtrl;
  late final AnimationController _lensLiftCtrl;
  bool _isDragging = false;
  int _liveIndex = 0;

  @override
  void initState() {
    super.initState();
    _liveIndex = widget.selectedIndex;
    _pillCtrl = AnimationController.unbounded(
      vsync: this,
      value: widget.selectedIndex.toDouble(),
    )..addListener(_syncLensLift);

    _lensLiftCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 280),
      value: 0.0,
    );
  }

  void _syncLensLift() {
    if (_isDragging) return;
    final speed = _pillCtrl.velocity.abs();
    final dist = (_pillCtrl.value - widget.selectedIndex).abs();
    if (speed > 0.25 || dist > 0.09) {
      if (_lensLiftCtrl.status != AnimationStatus.forward &&
          _lensLiftCtrl.value < 0.98) {
        _lensLiftCtrl.forward();
      }
    } else if (_lensLiftCtrl.value > 0.0 &&
        _lensLiftCtrl.status != AnimationStatus.reverse) {
      _lensLiftCtrl.reverse();
    }
  }

  @override
  void didUpdateWidget(covariant LiquidGlassDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex && !_isDragging) {
      _liveIndex = widget.selectedIndex;
      _lensLiftCtrl.forward();
      _animatePillTo(widget.selectedIndex.toDouble(), _pillCtrl.velocity);
    }
  }

  void _animatePillTo(double target, double initialVelocity) {
    final sim = SpringSimulation(
      _spring,
      _pillCtrl.value,
      target,
      initialVelocity,
    );
    _pillCtrl.animateWith(sim).whenComplete(() {
      if (mounted && !_isDragging) {
        _lensLiftCtrl.reverse();
      }
    });
  }

  void _handleDragStart(DragStartDetails details, double trackWidth) {
    _pillCtrl.stop();
    setState(() => _isDragging = true);
    _lensLiftCtrl.forward();
    HapticFeedback.selectionClick();
    _updateDragPosition(details.localPosition.dx, trackWidth);
  }

  void _handleDragUpdate(DragUpdateDetails details, double trackWidth) {
    _updateDragPosition(details.localPosition.dx, trackWidth);
  }

  void _updateDragPosition(double dx, double trackWidth) {
    final count = widget.items.length;
    if (trackWidth <= 0 || count == 0) return;
    final slotW = trackWidth / count;
    final raw = (dx / slotW) - 0.5;
    // Gentle rubber-band resistance past first/last tab edges
    double clamped;
    if (raw < 0) {
      clamped = raw * 0.28;
    } else if (raw > count - 1) {
      clamped = (count - 1) + (raw - (count - 1)) * 0.28;
    } else {
      clamped = raw;
    }
    _pillCtrl.value = clamped;

    final nearest = raw.round().clamp(0, count - 1);
    if (nearest != _liveIndex) {
      _liveIndex = nearest;
      HapticFeedback.selectionClick();
      widget.onSelect(nearest);
    }
  }

  void _handleDragEnd(DragEndDetails details, double trackWidth) {
    final count = widget.items.length;
    final slotW = trackWidth / count;
    final velocityInSlots =
        slotW > 0 ? details.velocity.pixelsPerSecond.dx / slotW : 0.0;
    final projected = _pillCtrl.value + velocityInSlots * 0.05;
    final target = projected.round().clamp(0, count - 1);

    setState(() {
      _isDragging = false;
      _liveIndex = target;
    });
    if (target != widget.selectedIndex) {
      HapticFeedback.selectionClick();
      widget.onSelect(target);
    }
    _animatePillTo(target.toDouble(), velocityInSlots.clamp(-14.0, 14.0));
  }

  void _handleDragCancel() {
    setState(() => _isDragging = false);
    _animatePillTo(widget.selectedIndex.toDouble(), 0.0);
  }

  @override
  void dispose() {
    _pillCtrl.dispose();
    _lensLiftCtrl.dispose();
    super.dispose();
  }

  Widget _buildTabRow({
    required ColorScheme scheme,
    required bool isDark,
    required bool magnifiedLayer,
  }) {
    final activeIdx = _isDragging ? _liveIndex : widget.selectedIndex;
    return Row(
      children: [
        for (var i = 0; i < widget.items.length; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: magnifiedLayer
                  ? null
                  : () {
                      if (i == widget.selectedIndex) {
                        // Replay a playful little lens pulse even on active tab tap
                        HapticFeedback.selectionClick();
                        _lensLiftCtrl
                            .forward(from: 0.0)
                            .whenComplete(() {
                              if (mounted && !_isDragging) {
                                _lensLiftCtrl.reverse();
                              }
                            });
                        return;
                      }
                      HapticFeedback.selectionClick();
                      _liveIndex = i;
                      widget.onSelect(i);
                    },
              child: _HeyBoxTabItem(
                item: widget.items[i],
                selected: activeIdx == i,
                accent: scheme.primary,
                muted: magnifiedLayer
                    ? (isDark
                          ? Colors.white.withValues(alpha: 0.92)
                          : const Color(0xFF101D17))
                    : scheme.onSurfaceVariant.withValues(alpha: 0.72),
                isDark: isDark,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = widget.useBlur;
    final count = widget.items.length;

    const dockHeight = 62.0;
    const padH = 6.0;
    const padV = 5.0;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: LayoutBuilder(
        builder: (context, outerConstraints) {
          final dockWidth = outerConstraints.maxWidth;
          final trackWidth = dockWidth - padH * 2;
          final trackHeight = dockHeight - padV * 2;
          final slotWidth = trackWidth / count;

          final baseSurface = Container(
            height: dockHeight,
            decoration: BoxDecoration(
              gradient: isDark
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF171E1B)
                            .withValues(alpha: useBlur ? 0.80 : 0.96),
                        const Color(0xFF0C100E)
                            .withValues(alpha: useBlur ? 0.88 : 0.98),
                      ],
                    )
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: useBlur ? 0.86 : 0.97),
                        const Color(0xFFF3F7F5)
                            .withValues(alpha: useBlur ? 0.82 : 0.96),
                      ],
                    ),
              borderRadius: BorderRadius.circular(dockHeight / 2),
              border: Border.all(
                color: (isDark ? Colors.white : Colors.black).withValues(
                  alpha: isDark ? 0.14 : 0.08,
                ),
                width: 0.95,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : const Color(0xFF28425E))
                      .withValues(alpha: isDark ? 0.56 : 0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
          );

          final clippedShell = useBlur
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(dockHeight / 2),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: baseSurface,
                  ),
                )
              : baseSurface;

          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (d) => _handleDragStart(d, trackWidth),
            onHorizontalDragUpdate: (d) => _handleDragUpdate(d, trackWidth),
            onHorizontalDragEnd: (d) => _handleDragEnd(d, trackWidth),
            onHorizontalDragCancel: _handleDragCancel,
            child: SizedBox(
              height: dockHeight,
              child: AnimatedBuilder(
                animation: Listenable.merge([_pillCtrl, _lensLiftCtrl]),
                builder: (context, _) {
                  final lift = Curves.easeOutCubic.transform(
                    _lensLiftCtrl.value,
                  );
                  final pos = _pillCtrl.value.clamp(-0.35, count - 0.65);
                  final speed = _pillCtrl.velocity.abs();

                  // Fluid droplet geometry:
                  // - At rest (lift=0): snug capsule inside the dock bar.
                  // - While gliding / dragging (lift->1): inflates into an
                  //   oversized crystal lens that rises gracefully past the
                  //   top & bottom rim of the dock bar (Reeden / iOS 26 style).
                  final stretchX =
                      (lift * 16.0) + (speed * 2.4).clamp(0.0, 22.0);
                  final inflateY = lift * 14.0;
                  final pillW = (slotWidth + stretchX).clamp(
                    slotWidth,
                    trackWidth + 8,
                  );
                  final pillH = trackHeight + inflateY;
                  final centerX = padH + (pos + 0.5) * slotWidth;
                  final pillLeft = (centerX - pillW / 2).clamp(
                    -4.0,
                    (dockWidth - pillW + 4.0).clamp(-4.0, double.infinity),
                  );
                  final pillTop = (dockHeight - pillH) / 2;

                  // Resting capsule geometry (stays neatly inside dock)
                  final restLeft = (centerX - slotWidth / 2).clamp(
                    padH,
                    (dockWidth - padH - slotWidth).clamp(padH, double.infinity),
                  );

                  final baseTabRow = Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: padH,
                      vertical: padV,
                    ),
                    child: _buildTabRow(
                      scheme: scheme,
                      isDark: isDark,
                      magnifiedLayer: false,
                    ),
                  );

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Frosted obsidian/porcelain dock shell
                      Positioned.fill(child: clippedShell),

                      // 2. Calm resting capsule behind the active tab (fades
                      //    out seamlessly as the lifted crystal lens takes over)
                      if (lift < 0.99)
                        Positioned(
                          left: restLeft,
                          top: padV,
                          width: slotWidth,
                          height: trackHeight,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: (1.0 - lift * 0.9).clamp(0.0, 1.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isDark
                                        ? [
                                            scheme.primary
                                                .withValues(alpha: 0.24),
                                            scheme.primary
                                                .withValues(alpha: 0.12),
                                          ]
                                        : [
                                            scheme.primary
                                                .withValues(alpha: 0.14),
                                            scheme.primary
                                                .withValues(alpha: 0.07),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    trackHeight / 2,
                                  ),
                                  border: Border.all(
                                    color: scheme.primary.withValues(
                                      alpha: isDark ? 0.44 : 0.24,
                                    ),
                                    width: 0.85,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 3. Interactive HeyBox-style morphing tab row
                      Positioned.fill(child: baseTabRow),

                      // 4. Reeden-style Lifted Liquid Glass Magnifying Lens
                      //    (inflates above/below dock edge, refracts & magnifies
                      //    whatever icons pass beneath it!)
                      if (lift > 0.01)
                        Positioned(
                          left: pillLeft,
                          top: pillTop,
                          width: pillW,
                          height: pillH,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: lift.clamp(0.0, 1.0),
                              child: _LiquidGlassMagnifierLens(
                                width: pillW,
                                height: pillH,
                                dockWidth: dockWidth,
                                dockHeight: dockHeight,
                                pillLeft: pillLeft,
                                pillTop: pillTop,
                                lift: lift,
                                isDark: isDark,
                                accent: scheme.primary,
                                useBlur: useBlur,
                                magnifiedContent: SizedBox(
                                  width: dockWidth,
                                  height: dockHeight,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: padH,
                                      vertical: padV,
                                    ),
                                    child: _buildTabRow(
                                      scheme: scheme,
                                      isDark: isDark,
                                      magnifiedLayer: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Crystal convex water/glass lens droplet that optically magnifies the
/// underlying dock icons as it glides or is dragged across tabs.
class _LiquidGlassMagnifierLens extends StatelessWidget {
  const _LiquidGlassMagnifierLens({
    required this.width,
    required this.height,
    required this.dockWidth,
    required this.dockHeight,
    required this.pillLeft,
    required this.pillTop,
    required this.lift,
    required this.isDark,
    required this.accent,
    required this.useBlur,
    required this.magnifiedContent,
  });

  final double width;
  final double height;
  final double dockWidth;
  final double dockHeight;
  final double pillLeft;
  final double pillTop;
  final double lift;
  final bool isDark;
  final Color accent;
  final bool useBlur;
  final Widget magnifiedContent;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);
    final zoom = 1.0 + 0.17 * lift;

    Widget lensBody = Stack(
      fit: StackFit.expand,
      children: [
        // Subtle optical frost behind the clear water droplet
        if (useBlur)
          BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 2.2 * lift,
              sigmaY: 2.2 * lift,
            ),
            child: const SizedBox.expand(),
          ),
        // Clear crystal glass interior tint
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      Colors.white.withValues(alpha: 0.16),
                      accent.withValues(alpha: 0.11),
                      const Color(0xFF0A1410).withValues(alpha: 0.22),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.72),
                      Colors.white.withValues(alpha: 0.34),
                      accent.withValues(alpha: 0.08),
                    ],
              stops: const [0.0, 0.48, 1.0],
            ),
          ),
        ),
        // Optically magnified mirror of the dock items directly under the lens!
        Transform.scale(
          scale: zoom,
          alignment: Alignment.center,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: dockWidth,
            maxWidth: dockWidth,
            minHeight: dockHeight,
            maxHeight: dockHeight,
            child: Transform.translate(
              offset: Offset(-pillLeft, -pillTop),
              child: magnifiedContent,
            ),
          ),
        ),
        // Specular meniscus highlight + chromatic refraction rim
        CustomPaint(
          painter: _LiquidLensRimPainter(
            isDark: isDark,
            accent: accent,
          ),
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF1F354C))
                .withValues(alpha: isDark ? 0.52 : 0.16),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
            blurRadius: 14,
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: lensBody,
      ),
    );
  }
}

class _LiquidLensRimPainter extends CustomPainter {
  const _LiquidLensRimPainter({
    required this.isDark,
    required this.accent,
  });

  final bool isDark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(size.height / 2),
    );

    // Top curved white specular glaze (liquid glass dome highlight)
    final topGlaze = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.34 : 0.82),
          Colors.white.withValues(alpha: isDark ? 0.05 : 0.14),
          Colors.transparent,
        ],
        stops: const [0.0, 0.36, 0.65],
      ).createShader(rect);
    canvas.drawRRect(rrect, topGlaze);

    // Bottom internal caustic bounce
    final caustic = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 1.15),
        radius: 0.9,
        colors: [
          accent.withValues(alpha: isDark ? 0.28 : 0.18),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, caustic);

    // Crisp luminous liquid-glass rim border (bright top, subtle sides, tinted bottom)
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.65),
                accent.withValues(alpha: 0.45),
                Colors.white.withValues(alpha: 0.25),
              ]
            : [
                Colors.white.withValues(alpha: 0.98),
                accent.withValues(alpha: 0.30),
                Colors.white.withValues(alpha: 0.85),
              ],
      ).createShader(rect);
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidLensRimPainter old) =>
      old.isDark != isDark || old.accent != accent;
}

/// Individual tab button hosting a HeyBox-style bespoke morphing vector icon.
class _HeyBoxTabItem extends StatefulWidget {
  const _HeyBoxTabItem({
    required this.item,
    required this.selected,
    required this.accent,
    required this.muted,
    required this.isDark,
  });

  final LiquidDockItem item;
  final bool selected;
  final Color accent;
  final Color muted;
  final bool isDark;

  @override
  State<_HeyBoxTabItem> createState() => _HeyBoxTabItemState();
}

class _HeyBoxTabItemState extends State<_HeyBoxTabItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _morphCtrl;

  @override
  void initState() {
    super.initState();
    _morphCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
      reverseDuration: const Duration(milliseconds: 220),
      value: widget.selected ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant _HeyBoxTabItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      if (widget.selected) {
        _morphCtrl.forward(from: 0.0);
      } else {
        _morphCtrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _morphCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labelColor = widget.selected ? widget.accent : widget.muted;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _morphCtrl,
          builder: (context, _) {
            final raw = _morphCtrl.value;
            final curved = widget.selected
                ? Curves.easeOutBack.transform(raw)
                : Curves.easeOutCubic.transform(raw);
            final popScale = 1.0 +
                math.sin(raw * math.pi) * (widget.selected ? 0.14 : 0.0);

            return Transform.scale(
              scale: popScale,
              child: SizedBox(
                width: 24,
                height: 24,
                child: CustomPaint(
                  painter: _MorphingDockIconPainter(
                    kind: widget.item.kind,
                    t: raw,
                    elasticT: curved,
                    accent: widget.accent,
                    muted: widget.muted,
                    isDark: widget.isDark,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 2),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          style: TextStyle(
            fontSize: widget.selected ? 10.5 : 10,
            fontWeight: widget.selected ? FontWeight.w800 : FontWeight.w500,
            color: labelColor,
            letterSpacing: widget.selected ? 0.15 : 0.0,
          ),
          child: Text(widget.item.label),
        ),
      ],
    );
  }
}

/// Draws each of the 5 campus app tabs as a crisp minimalist outline at `t=0`,
/// morphing with bespoke elastic choreography into a page-themed emblem at `t=1`.
class _MorphingDockIconPainter extends CustomPainter {
  const _MorphingDockIconPainter({
    required this.kind,
    required this.t,
    required this.elasticT,
    required this.accent,
    required this.muted,
    required this.isDark,
  });

  final DockIconKind kind;
  final double t; // clamped 0..1
  final double elasticT; // may overshoot slightly > 1.0
  final Color accent;
  final Color muted;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final color = Color.lerp(muted, accent, t.clamp(0.0, 1.0))!;
    final contrastInk = isDark ? const Color(0xFF07130D) : Colors.white;

    switch (kind) {
      case DockIconKind.archive:
        _paintArchive(canvas, color, contrastInk);
      case DockIconKind.schedule:
        _paintSchedule(canvas, color, contrastInk);
      case DockIconKind.study:
        _paintStudy(canvas, color, contrastInk);
      case DockIconKind.campus:
        _paintCampus(canvas, color, contrastInk);
      case DockIconKind.settings:
        _paintSettings(canvas, color, contrastInk);
    }

    canvas.restore();
  }

  /// 1. 档案: Clean hollow folder outline -> fans open a rear translucent glass
  ///    archive card + fills front folder with glowing dot & mini timeline bar!
  void _paintArchive(Canvas canvas, Color color, Color contrastInk) {
    final e = elasticT;
    // Rear fanned glass card that peeks out as t -> 1
    if (t > 0.04) {
      canvas.save();
      canvas.translate(12, 13);
      canvas.rotate(-0.22 * e);
      canvas.translate(-12, -13);
      final rearRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(4.5, 4.2 - 1.2 * e, 15.0, 11.5),
        const Radius.circular(3.2),
      );
      canvas.drawRRect(
        rearRect,
        Paint()..color = accent.withValues(alpha: (0.34 * t).clamp(0.0, 0.5)),
      );
      canvas.restore();
    }

    // Front folder silhouette with curved tab shoulder
    final folder = Path()
      ..moveTo(3.5, 9.0)
      ..quadraticBezierTo(3.5, 6.2, 6.2, 6.2)
      ..lineTo(9.4, 6.2)
      ..quadraticBezierTo(10.8, 6.2, 11.6, 7.6)
      ..lineTo(12.2, 8.4)
      ..lineTo(18.0, 8.4)
      ..quadraticBezierTo(20.5, 8.4, 20.5, 10.9)
      ..lineTo(20.5, 17.5)
      ..quadraticBezierTo(20.5, 20.0, 18.0, 20.0)
      ..lineTo(6.0, 20.0)
      ..quadraticBezierTo(3.5, 20.0, 3.5, 17.5)
      ..close();

    if (t > 0.05) {
      canvas.drawPath(
        folder,
        Paint()..color = color.withValues(alpha: t.clamp(0.0, 1.0)),
      );
    }
    canvas.drawPath(
      folder,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeJoin = StrokeJoin.round,
    );

    // Inside details that pop in when selected: glowing progress pill & dot
    if (t > 0.25) {
      final alpha = ((t - 0.25) / 0.75).clamp(0.0, 1.0);
      final innerPaint = Paint()
        ..color = contrastInk.withValues(alpha: alpha * 0.92)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.9;
      final barLen = 5.8 * e.clamp(0.0, 1.15);
      canvas.drawLine(
        const Offset(7.2, 14.4),
        Offset(7.2 + barLen, 14.4),
        innerPaint,
      );
      canvas.drawCircle(
        Offset(16.6, 14.4),
        1.35 * alpha,
        Paint()..color = contrastInk.withValues(alpha: alpha),
      );
    }
  }

  /// 2. 课表: Minimalist 2x2 outlined grid -> morphs into an actual staggered
  ///    timetable layout (tall 2-period course card + 2 short course cards + dot)!
  void _paintSchedule(Canvas canvas, Color color, Color contrastInk) {
    final e = elasticT;
    final fillAlpha = t.clamp(0.0, 1.0);
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7;

    void drawCell(Rect r, double rad, {bool soft = false}) {
      final rr = RRect.fromRectAndRadius(r, Radius.circular(rad));
      if (fillAlpha > 0.05) {
        canvas.drawRRect(
          rr,
          Paint()
            ..color = color.withValues(
              alpha: soft ? fillAlpha * 0.45 : fillAlpha,
            ),
        );
      }
      if (fillAlpha < 0.95) {
        canvas.drawRRect(rr, strokePaint);
      }
    }

    // Top-left cell stretches vertically downward into a tall 2-section class block
    final tallH = lerpDouble(6.6, 15.6, e.clamp(0.0, 1.12))!;
    drawCell(Rect.fromLTWH(3.8, 4.2, 7.2, tallH), 2.4);

    // Bottom-left cell shrinks away into the tall block as it merges
    if (t < 0.85) {
      final shrink = (1.0 - t / 0.85).clamp(0.0, 1.0);
      final h = 6.6 * shrink;
      drawCell(Rect.fromLTWH(3.8, 13.2 + (6.6 - h), 7.2, h), 2.2);
    }

    // Top-right cell shifts into a neat morning class pill
    final trH = lerpDouble(6.6, 6.2, e.clamp(0.0, 1.1))!;
    drawCell(Rect.fromLTWH(13.0, 4.2, 7.2, trH), 2.4, soft: t > 0.3);

    // Bottom-right cell lifts slightly into an afternoon class block
    final brTop = lerpDouble(13.2, 12.2, e.clamp(0.0, 1.12))!;
    final brH = lerpDouble(6.6, 7.6, e.clamp(0.0, 1.12))!;
    drawCell(Rect.fromLTWH(13.0, brTop, 7.2, brH), 2.4);

    // Mini class-line inside the tall left block when active
    if (t > 0.35) {
      final a = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
      canvas.drawLine(
        const Offset(5.9, 8.6),
        const Offset(8.9, 8.6),
        Paint()
          ..color = contrastInk.withValues(alpha: a * 0.9)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        const Offset(5.9, 11.8),
        const Offset(8.1, 11.8),
        Paint()
          ..color = contrastInk.withValues(alpha: a * 0.65)
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// 3. 学习: Clean closed/outlined book -> flaps open outward with spring wings
  ///    and pops a shining 4-point GPA sparkle star out of the center spine!
  void _paintStudy(Canvas canvas, Color color, Color contrastInk) {
    final e = elasticT;
    final wingSpread = lerpDouble(0.0, 2.2, e.clamp(0.0, 1.15))!;
    final spineDrop = lerpDouble(0.0, 1.8, e.clamp(0.0, 1.15))!;

    // Left page
    final leftPage = Path()
      ..moveTo(12.0, 8.2 + spineDrop)
      ..quadraticBezierTo(8.5, 6.2 - wingSpread * 0.4, 3.6, 7.2 - wingSpread * 0.3)
      ..lineTo(3.6, 18.4)
      ..quadraticBezierTo(8.4, 17.5, 12.0, 19.6)
      ..close();

    // Right page
    final rightPage = Path()
      ..moveTo(12.0, 8.2 + spineDrop)
      ..quadraticBezierTo(15.5, 6.2 - wingSpread * 0.4, 20.4, 7.2 - wingSpread * 0.3)
      ..lineTo(20.4, 18.4)
      ..quadraticBezierTo(15.6, 17.5, 12.0, 19.6)
      ..close();

    if (t > 0.05) {
      final fill = Paint()..color = color.withValues(alpha: t.clamp(0.0, 1.0));
      canvas.drawPath(leftPage, fill);
      canvas.drawPath(
        rightPage,
        Paint()..color = color.withValues(alpha: (t * 0.82).clamp(0.0, 1.0)),
      );
    }

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(leftPage, stroke);
    canvas.drawPath(rightPage, stroke);

    // Center spine contrast crease when filled
    if (t > 0.3) {
      canvas.drawLine(
        Offset(12.0, 9.2 + spineDrop),
        const Offset(12.0, 19.0),
        Paint()
          ..color = contrastInk.withValues(alpha: ((t - 0.3) / 0.7).clamp(0.0, 0.85))
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Popping 4-point academic star rising above the open book!
    if (t > 0.15) {
      final st = ((e - 0.15) / 0.85).clamp(0.0, 1.25);
      final cy = lerpDouble(9.5, 4.3, st.clamp(0.0, 1.15))!;
      final r = 2.7 * st.clamp(0.0, 1.15);
      final star = Path()
        ..moveTo(12, cy - r)
        ..quadraticBezierTo(12, cy, 12 + r, cy)
        ..quadraticBezierTo(12, cy, 12, cy + r)
        ..quadraticBezierTo(12, cy, 12 - r, cy)
        ..quadraticBezierTo(12, cy, 12, cy - r)
        ..close();
      canvas.drawPath(
        star,
        Paint()..color = accent.withValues(alpha: t.clamp(0.0, 1.0)),
      );
    }
  }

  /// 4. 校园: Minimal hollow compass ring -> fills dial & spins a crisp
  ///    two-tone diamond compass needle elastically into northeast bearing!
  void _paintCampus(Canvas canvas, Color color, Color contrastInk) {
    final center = const Offset(12, 12);
    const radius = 8.4;

    if (t > 0.05) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = color.withValues(alpha: t.clamp(0.0, 1.0)),
      );
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75,
    );

    // Spinning compass needle (rotates ~150 deg with spring overshoot!)
    canvas.save();
    canvas.translate(12, 12);
    final angle = lerpDouble(-2.35, 0.0, elasticT)!;
    canvas.rotate(angle);
    final needleScale = lerpDouble(0.72, 1.04, elasticT.clamp(0.0, 1.15))!;
    canvas.scale(needleScale, needleScale);

    // North-East pointer half
    final north = Path()
      ..moveTo(4.2, -4.2)
      ..lineTo(1.5, 1.5)
      ..lineTo(-1.5, -1.5)
      ..close();
    // South-West tail half
    final south = Path()
      ..moveTo(-4.2, 4.2)
      ..lineTo(-1.5, -1.5)
      ..lineTo(1.5, 1.5)
      ..close();

    final needleColor = Color.lerp(color, contrastInk, t.clamp(0.0, 1.0))!;
    canvas.drawPath(north, Paint()..color = needleColor);
    canvas.drawPath(
      south,
      Paint()..color = needleColor.withValues(alpha: 0.45),
    );
    canvas.drawCircle(
      Offset.zero,
      1.15,
      Paint()..color = Color.lerp(contrastInk, color, t.clamp(0.0, 1.0))!,
    );
    canvas.restore();
  }

  /// 5. 设置: Minimal outlined dual sliders -> top & bottom knobs physically
  ///    glide to opposite ends with spring bounce and light up active tracks!
  void _paintSettings(Canvas canvas, Color color, Color contrastInk) {
    final e = elasticT;
    final topKnobX = lerpDouble(8.2, 16.0, e)!;
    final botKnobX = lerpDouble(15.8, 8.0, e)!;

    final trackPaint = Paint()
      ..color = color.withValues(alpha: lerpDouble(0.85, 0.35, t)!)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    // Base tracks
    canvas.drawLine(const Offset(4.0, 8.2), const Offset(20.0, 8.2), trackPaint);
    canvas.drawLine(
      const Offset(4.0, 15.8),
      const Offset(20.0, 15.8),
      trackPaint,
    );

    // Active lit track segments when selected
    if (t > 0.05) {
      final litPaint = Paint()
        ..color = color
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(4.0, 8.2), Offset(topKnobX, 8.2), litPaint);
      canvas.drawLine(Offset(botKnobX, 15.8), const Offset(20.0, 15.8), litPaint);
    }

    void drawKnob(double cx, double cy) {
      final r = lerpDouble(2.3, 3.0, t.clamp(0.0, 1.0))!;
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()..color = Color.lerp(contrastInk, color, t.clamp(0.0, 1.0))!,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.75,
      );
      if (t > 0.35) {
        canvas.drawCircle(
          Offset(cx, cy),
          1.1 * ((t - 0.35) / 0.65).clamp(0.0, 1.0),
          Paint()..color = contrastInk,
        );
      }
    }

    drawKnob(topKnobX, 8.2);
    drawKnob(botKnobX, 15.8);
  }

  @override
  bool shouldRepaint(covariant _MorphingDockIconPainter old) =>
      old.t != t ||
      old.elasticT != elasticT ||
      old.accent != accent ||
      old.muted != muted ||
      old.isDark != isDark ||
      old.kind != kind;
}
