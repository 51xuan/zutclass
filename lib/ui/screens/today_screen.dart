import 'dart:async';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import 'global_search_sheet.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.onOpenElectricity,
    required this.onOpenWeek,
  });

  final VoidCallback onOpenElectricity;
  final VoidCallback onOpenWeek;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _greeting() {
    final h = _now.hour;
    if (h < 6) return '夜深了';
    if (h < 11) return '早安';
    if (h < 14) return '中午好';
    if (h < 18) return '下午好';
    return '晚上好';
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final week = controller.currentWeek;
    final todayResolved = controller.resolveDayCourses(_now);
    final todayCourses = todayResolved.courses;
    final todayAdjustment = todayResolved.adjustment;
    final tomorrow = _now.add(const Duration(days: 1));
    final tomorrowCourses = controller.resolveDayCourses(tomorrow).courses;
    final status = ScheduleAnalyzer.evaluate(
      todayCourses: todayCourses,
      bells: controller.bells,
      now: _now,
    );
    final nowMin = _now.hour * 60 + _now.minute;
    final finishedCount = todayCourses.where((c) {
      if (c.cancelled) return false;
      final (_, end) = c.minuteBoundsFor(controller.bells);
      return end <= nowMin;
    }).length;
    final dayProgress = todayCourses.isEmpty
        ? 1.0
        : (finishedCount / todayCourses.length).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() => _now = DateTime.now());
            await controller.refreshWeather();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 104),
            children: [
              _buildCleanHeader(context, controller, week),
              if (todayAdjustment != null) ...[
                const SizedBox(height: 10),
                GlassCard(
                  enableBlur: controller.glassEffect,
                  radius: 14,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '今日已启用调休规则：${todayAdjustment.summary}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _buildHeroRingCard(
                context,
                controller,
                status,
                dayProgress: status.phase == ClassPhase.ongoing
                    ? status.progress
                    : dayProgress,
                finishedCount: finishedCount,
                totalToday: todayCourses.length,
              ),
              const SizedBox(height: 20),
              // Section header directly on canvas (no card-inside-card!)
              Row(
                children: [
                  Text(
                    '今日日程',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${todayCourses.length} 节',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: widget.onOpenWeek,
                    child: const Text('全部周课表 ›'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (todayCourses.isEmpty)
                GlassCard(
                  enableBlur: controller.glassEffect,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 22,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.spa_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        size: 26,
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '今天没有安排课程',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '适合去龙湖图书馆自习，或整理一下作业待办',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (var i = 0; i < todayCourses.length; i++) ...[
                  _buildFloatingClassCard(
                    context,
                    controller,
                    todayCourses[i],
                    nowMin: nowMin,
                  ),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 10),
              _buildSymmetricBentoRow(context, controller, tomorrowCourses),
              if (controller.showCat) ...[
                const SizedBox(height: 12),
                _buildMinimalCatBar(context, controller),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCleanHeader(
    BuildContext context,
    AppController controller,
    int week,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final dateStr = DateFormat('M月d日').format(_now);
    final w = controller.weather;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$dateStr · ${weekdayFullNames[_now.weekday - 1]} · 第$week周',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${_greeting()}，${controller.userNickname}',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
        ),
        GlassCard(
          enableBlur: controller.glassEffect,
          radius: 16,
          padding: const EdgeInsets.all(9),
          onTap: () {
            Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
            );
          },
          child: Icon(Icons.search_rounded, size: 19, color: scheme.primary),
        ),
        const SizedBox(width: 8),
        GlassCard(
          enableBlur: controller.glassEffect,
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onTap: controller.refreshWeather,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                w != null && w.weatherCode >= 51
                    ? Icons.umbrella_rounded
                    : Icons.wb_cloudy_outlined,
                size: 16,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    w == null
                        ? controller.campus.label
                        : '${w.temperature.toStringAsFixed(0)}° ${w.description}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    controller.campus.label,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroRingCard(
    BuildContext context,
    AppController controller,
    LiveClassStatus status, {
    required double dayProgress,
    required int finishedCount,
    required int totalToday,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final course = status.course;

    final statusPill = switch (status.phase) {
      ClassPhase.ongoing => '正在上课',
      ClassPhase.upcoming => '下一节提醒',
      ClassPhase.finished => '今日已完结',
      ClassPhase.empty => '今日无课',
    };

    final ringCenter = switch (status.phase) {
      ClassPhase.ongoing => '${status.remainingMinutes}m',
      ClassPhase.upcoming => '${status.remainingMinutes}m',
      ClassPhase.finished => '$finishedCount/$totalToday',
      ClassPhase.empty => '空闲',
    };

    final ringSub = switch (status.phase) {
      ClassPhase.ongoing => '距下课',
      ClassPhase.upcoming => '距上课',
      ClassPhase.finished => '已完成',
      ClassPhase.empty => '今日',
    };

    return GlassCard(
      enableBlur: controller.glassEffect,
      radius: 26,
      padding: const EdgeInsets.all(20),
      onTap: widget.onOpenWeek,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statusPill,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (course != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        course.timeRangeFor(controller.bells),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  course != null ? course.name : status.headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  course != null
                      ? [
                          if (course.room.isNotEmpty) course.room,
                          if (course.teacher.isNotEmpty) course.teacher,
                        ].join(' · ')
                      : (controller.weather?.advice ?? status.detail),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 72,
            height: 72,
            child: CustomPaint(
              painter: _RingGaugePainter(
                progress: dayProgress,
                color: scheme.primary,
                track: scheme.primary.withValues(alpha: 0.13),
                strokeWidth: 7,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ringCenter,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: scheme.primary,
                      ),
                    ),
                    Text(
                      ringSub,
                      style: TextStyle(
                        fontSize: 9.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingClassCard(
    BuildContext context,
    AppController controller,
    Course course, {
    required int nowMin,
  }) {
    final (start, end) = course.minuteBoundsFor(controller.bells);
    final isOngoing = !course.cancelled && nowMin >= start && nowMin < end;
    final isDone = !course.cancelled && nowMin >= end;
    final brightness = Theme.of(context).brightness;
    final swatch = ZutAppTheme.swatchOf(course.colorIndex);
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      enableBlur: controller.glassEffect,
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: widget.onOpenWeek,
      child: Row(
        children: [
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  swatch.fill(brightness),
                  swatch.fillEnd(brightness),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  formatClockMinutes(start),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: swatch.ink(brightness),
                  ),
                ),
                Text(
                  '${course.startSection}-${course.endSection}节',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: swatch.ink(brightness).withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        course.cancelled
                            ? '${course.name}（停课）'
                            : course.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDone ? scheme.onSurfaceVariant : null,
                          decoration: course.cancelled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    if (isOngoing)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: swatch.accent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '进行中',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    if (course.room.isNotEmpty) ...[
                      Icon(
                        Icons.place_outlined,
                        size: 13.5,
                        color: swatch.accent,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          [
                            course.room,
                            if (course.teacher.isNotEmpty) course.teacher,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ] else if (course.teacher.isNotEmpty)
                      Text(
                        course.teacher,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Strictly equal-height Bento row via IntrinsicHeight.
  Widget _buildSymmetricBentoRow(
    BuildContext context,
    AppController controller,
    List<Course> tomorrowCourses,
  ) {
    final elec = controller.electricity;
    final latest = elec.latest;
    final daysLeft = elec.estimatedDaysLeft(now: _now);
    final scheme = Theme.of(context).colorScheme;
    final isLow = elec.isLow;
    final kwhRatio = latest == null ? 0.0 : (latest.kwh / 100.0).clamp(0.08, 1.0);

    final nextEvents = ZutAcademicCalendar.officialEvents
        .where((e) => e.daysUntil(_now) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final nextEv = nextEvents.isEmpty ? null : nextEvents.first;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GlassCard(
              enableBlur: controller.glassEffect,
              radius: 22,
              padding: const EdgeInsets.all(16),
              onTap: widget.onOpenElectricity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: isLow ? scheme.error : scheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          elec.roomNo.isEmpty ? '宿舍电量' : elec.roomLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: CustomPaint(
                          painter: _RingGaugePainter(
                            progress: kwhRatio,
                            color: isLow ? scheme.error : scheme.primary,
                            track: scheme.outlineVariant.withValues(alpha: 0.3),
                            strokeWidth: 5,
                          ),
                          child: Center(
                            child: Text(
                              latest == null
                                  ? '--'
                                  : latest.kwh.toStringAsFixed(0),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: isLow ? scheme.error : scheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              latest == null
                                  ? '未记录'
                                  : '${latest.kwh.toStringAsFixed(1)} 度',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              daysLeft == null
                                  ? '点击录入'
                                  : '约用 ${daysLeft.toStringAsFixed(0)} 天',
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GlassCard(
              enableBlur: controller.glassEffect,
              radius: 22,
              padding: const EdgeInsets.all(16),
              onTap: widget.onOpenWeek,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.event_outlined,
                        size: 15,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '明日 ${tomorrowCourses.length} 节课',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (nextEv != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${nextEv.daysUntil(_now)}',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: scheme.primary,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '天后 ${nextEv.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    const Text(
                      '新学期加油',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    tomorrowCourses.isEmpty
                        ? '明天全天无课'
                        : '首节：${tomorrowCourses.first.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMinimalCatBar(BuildContext context, AppController controller) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      enableBlur: controller.glassEffect,
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      onTap: controller.petCat,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0DD),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Text('🐱', style: TextStyle(fontSize: 15)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              controller.catMessage,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '♥ ${controller.catPets}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingGaugePainter extends CustomPainter {
  const _RingGaugePainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color track;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = 2 * math.pi * progress.clamp(0.03, 1.0);
    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingGaugePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
