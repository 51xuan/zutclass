import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/course.dart';
import '../../core/state/app_controller.dart';
import '../../theme/app_theme.dart';

enum _PosterStyle { frostWhite, warmCream, longhuMist, midnightGlass }

class SchedulePosterScreen extends StatefulWidget {
  const SchedulePosterScreen({
    super.key,
    required this.week,
    required this.controller,
  });

  final int week;
  final AppController controller;

  @override
  State<SchedulePosterScreen> createState() => _SchedulePosterScreenState();
}

class _SchedulePosterScreenState extends State<SchedulePosterScreen> {
  static const _galleryChannel = MethodChannel('cn.edu.zut.zutclass/gallery');

  final GlobalKey _posterKey = GlobalKey();
  bool _lockScreenMode = true;
  _PosterStyle _style = _PosterStyle.frostWhite;
  bool _saving = false;

  (Color bgTop, Color bgBottom, Color ink, Color muted, Brightness bright)
  _styleColors() => switch (_style) {
    _PosterStyle.frostWhite => (
      const Color(0xFFF6F9FC),
      const Color(0xFFEAF2F8),
      const Color(0xFF152433),
      const Color(0xFF66788A),
      Brightness.light,
    ),
    _PosterStyle.warmCream => (
      const Color(0xFFFDFBF5),
      const Color(0xFFF5ECE0),
      const Color(0xFF342419),
      const Color(0xFF836F5E),
      Brightness.light,
    ),
    _PosterStyle.longhuMist => (
      const Color(0xFFECF7F1),
      const Color(0xFFE3F0F8),
      const Color(0xFF123026),
      const Color(0xFF537368),
      Brightness.light,
    ),
    _PosterStyle.midnightGlass => (
      const Color(0xFF10161D),
      const Color(0xFF1B2430),
      const Color(0xFFF0F4F8),
      const Color(0xFF93A3B5),
      Brightness.dark,
    ),
  };

  String _styleLabel(_PosterStyle s) => switch (s) {
    _PosterStyle.frostWhite => '霜白极简',
    _PosterStyle.warmCream => '奶油暖纸',
    _PosterStyle.longhuMist => '龙湖清岚',
    _PosterStyle.midnightGlass => '深邃暗夜',
  };

  Future<void> _saveToGallery() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final boundary =
          _posterKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('画布未就绪');
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('图片编码失败');
      final bytes = byteData.buffer.asUint8List();
      final name =
          'ZUTClass_W${widget.week}_${_lockScreenMode ? "lockscreen" : "poster"}_${DateTime.now().millisecondsSinceEpoch}.png';

      final savedPath = await _galleryChannel.invokeMethod<String>('savePng', {
        'bytes': bytes,
        'filename': name,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null && savedPath.isNotEmpty
                ? '已保存高清图片到系统相册（Pictures/ZUTClass）！'
                : '高清课表图片已保存到相册！',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('保存失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bgTop, bgBottom, ink, muted, bright) = _styleColors();
    final dayCount = widget.controller.showWeekend ? 7 : 5;
    final weekCourses = widget.controller.courses
        .where(
          (c) =>
              c.dayOfWeek <= dayCount &&
              !c.cancelled &&
              c.occursInWeek(widget.week),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('生成课表 / 锁屏壁纸'),
        actions: [
          FilledButton.icon(
            onPressed: _saving ? null : _saveToGallery,
            icon: _saving
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_alt_rounded, size: 18),
            label: const Text('存相册'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('手机锁屏壁纸 (9:19.5)')),
                ButtonSegment(value: false, label: Text('周课表分享图 (3:4)')),
              ],
              selected: {_lockScreenMode},
              onSelectionChanged: (s) =>
                  setState(() => _lockScreenMode = s.first),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                for (final st in _PosterStyle.values) ...[
                  ChoiceChip(
                    label: Text(_styleLabel(st)),
                    selected: _style == st,
                    onSelected: (_) => setState(() => _style = st),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AspectRatio(
                  aspectRatio: _lockScreenMode ? (9 / 19.5) : (3 / 4),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RepaintBoundary(
                      key: _posterKey,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [bgTop, bgBottom],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          12,
                          _lockScreenMode ? 68 : 16,
                          12,
                          14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '中原工学院 · 第 ${widget.week} 周',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  widget.controller.campus.label,
                                  style: TextStyle(
                                    color: muted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Weekday bar
                            Padding(
                              padding: const EdgeInsets.only(left: 18),
                              child: Row(
                                children: [
                                  for (var d = 1; d <= dayCount; d++)
                                    Expanded(
                                      child: Center(
                                        child: Text(
                                          weekdayShortNames[d - 1],
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (ctx, box) {
                                  final rowH = box.maxHeight / 10;
                                  final colW = (box.maxWidth - 18) / dayCount;
                                  return Row(
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        child: Column(
                                          children: [
                                            for (var s = 1; s <= 10; s++)
                                              SizedBox(
                                                height: rowH,
                                                child: Center(
                                                  child: Text(
                                                    '$s',
                                                    style: TextStyle(
                                                      color: muted.withValues(
                                                        alpha: 0.75,
                                                      ),
                                                      fontSize: 8,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Stack(
                                          children: [
                                            for (var r = 1; r < 10; r++)
                                              Positioned(
                                                top: r * rowH,
                                                left: 0,
                                                right: 0,
                                                child: Container(
                                                  height: 0.5,
                                                  color: muted.withValues(
                                                    alpha: 0.16,
                                                  ),
                                                ),
                                              ),
                                            for (final c in weekCourses)
                                              Positioned(
                                                left:
                                                    (c.dayOfWeek - 1) * colW +
                                                    1.5,
                                                top:
                                                    (c.startSection - 1) *
                                                        rowH +
                                                    1.5,
                                                width: colW - 3,
                                                height: c.span * rowH - 3,
                                                child: _PosterCourseBlock(
                                                  course: c,
                                                  brightness: bright,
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
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Text(
                                  '博学弘德 · 自强不息',
                                  style: TextStyle(
                                    color: muted.withValues(alpha: 0.75),
                                    fontSize: 8.5,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'ZUTClass',
                                  style: TextStyle(
                                    color: muted.withValues(alpha: 0.75),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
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
        ],
      ),
    );
  }
}

class _PosterCourseBlock extends StatelessWidget {
  const _PosterCourseBlock({
    required this.course,
    required this.brightness,
  });

  final Course course;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final swatch = ZutAppTheme.swatchOf(course.colorIndex);
    final ink = swatch.ink(brightness);
    return Container(
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: swatch.fill(brightness).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: swatch.accent.withValues(alpha: 0.35),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            course.name,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: ink,
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          if (course.room.isNotEmpty) ...[
            const SizedBox(height: 1.5),
            Text(
              course.room,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink.withValues(alpha: 0.76),
                fontSize: 6.5,
                height: 1.1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
