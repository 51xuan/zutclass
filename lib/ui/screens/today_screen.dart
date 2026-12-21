import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/glass_card.dart';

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
  bool _catBouncing = false;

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

  Future<void> _tapCat(AppController controller) async {
    setState(() => _catBouncing = true);
    await controller.petCat();
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (mounted) setState(() => _catBouncing = false);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final week = controller.currentWeek;
    final todayCourses = ScheduleAnalyzer.coursesForDay(
      controller.courses,
      week,
      _now.weekday,
    );
    final tomorrow = _now.add(const Duration(days: 1));
    final tomorrowWeek = tomorrow.weekday == 1 ? week + 1 : week;
    final tomorrowCourses = ScheduleAnalyzer.coursesForDay(
      controller.courses,
      tomorrowWeek,
      tomorrow.weekday,
    );
    final status = ScheduleAnalyzer.evaluate(
      todayCourses: todayCourses,
      bells: controller.bells,
      now: _now,
    );
    final nowMin = _now.hour * 60 + _now.minute;
    final remainingCount = todayCourses.where((c) {
      if (c.cancelled) return false;
      final (_, end) = c.minuteBoundsFor(controller.bells);
      return end > nowMin;
    }).length;

    final modules = <String, Widget>{
      'countdown': _buildHeroCountdown(context, controller, status),
      'today_classes': _buildTimelineCard(
        context,
        controller,
        todayCourses,
        nowMin,
      ),
      'electricity': _buildBentoRow(context, controller, tomorrowCourses),
      if (controller.showCat) 'cat': _buildCatStrip(context, controller),
    };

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
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 112),
            children: [
              _buildEditorialHeader(
                context,
                controller,
                week,
                todayCourses.length,
                remainingCount,
              ),
              const SizedBox(height: 18),
              for (final key in controller.homeOrder)
                if (modules.containsKey(key)) ...[
                  modules[key]!,
                  const SizedBox(height: 14),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditorialHeader(
    BuildContext context,
    AppController controller,
    int week,
    int totalToday,
    int remainingCount,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dateStr = DateFormat('M月d日').format(_now);
    final w = controller.weather;

    final subtitle = totalToday == 0
        ? '今日无课 · 享受属于自己的节奏'
        : (remainingCount == 0
              ? '今日 $totalToday 节课已全部完成'
              : '今天还有 $remainingCount 节课待上');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$dateStr · ${weekdayFullNames[_now.weekday - 1]} · 第 $week 周',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (w != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: 0.55,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${w.temperature.toStringAsFixed(0)}° ${w.description}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${_greeting()}，${controller.userNickname}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$subtitle · ${controller.campus.label}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (controller.showCat)
          GestureDetector(
            onTap: () => _tapCat(controller),
            child: AnimatedScale(
              scale: _catBouncing ? 1.14 : 1.0,
              duration: const Duration(milliseconds: 170),
              curve: Curves.easeOutBack,
              child: Container(
                width: 58,
                height: 58,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: CustomPaint(painter: _OrangeCatPainter()),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeroCountdown(
    BuildContext context,
    AppController controller,
    LiveClassStatus status,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final course = status.course;

    final badgeText = switch (status.phase) {
      ClassPhase.ongoing => '正在上课',
      ClassPhase.upcoming => '下一节',
      ClassPhase.finished => '今日已完结',
      ClassPhase.empty => '自由日程',
    };

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  scheme.primary.withValues(alpha: 0.34),
                  scheme.secondary.withValues(alpha: 0.18),
                ]
              : [
                  scheme.primary,
                  Color.lerp(scheme.primary, const Color(0xFF1E3A5F), 0.28)!,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.25),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: widget.onOpenWeek,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: status.phase == ClassPhase.ongoing
                                  ? const Color(0xFF7CFFB2)
                                  : Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            badgeText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (course != null)
                      Text(
                        course.timeRangeFor(controller.bells),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  course != null ? course.name : status.headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  status.detail,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                if (status.phase == ClassPhase.ongoing) ...[
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: status.progress,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                  ),
                ] else if (controller.weather != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        controller.weather!.weatherCode >= 51
                            ? Icons.umbrella_rounded
                            : Icons.tips_and_updates_outlined,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          controller.weather!.advice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineCard(
    BuildContext context,
    AppController controller,
    List<Course> todayCourses,
    int nowMin,
  ) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      enableBlur: controller.glassEffect,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '今日时间轴',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              Text(
                '${todayCourses.length} 节',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: widget.onOpenWeek,
                icon: const Icon(Icons.calendar_view_week_rounded, size: 16),
                label: const Text('周课表'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (todayCourses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.local_cafe_outlined,
                      size: 30,
                      color: scheme.primary.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '今天没有排课，去图书馆或好好充电吧',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            )
          else
            for (var i = 0; i < todayCourses.length; i++)
              _buildTimelineRow(
                context,
                controller,
                todayCourses[i],
                nowMin: nowMin,
                isLast: i == todayCourses.length - 1,
                brightness: brightness,
              ),
        ],
      ),
    );
  }

  Widget _buildTimelineRow(
    BuildContext context,
    AppController controller,
    Course course, {
    required int nowMin,
    required bool isLast,
    required Brightness brightness,
  }) {
    final (start, end) = course.minuteBoundsFor(controller.bells);
    final isOngoing = !course.cancelled && nowMin >= start && nowMin < end;
    final isDone = !course.cancelled && nowMin >= end;
    final swatch = ZutAppTheme.swatchOf(course.colorIndex);
    final scheme = Theme.of(context).colorScheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 48,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(height: 4),
                Text(
                  formatClockMinutes(start),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isOngoing ? FontWeight.w800 : FontWeight.w700,
                    color: isOngoing
                        ? scheme.primary
                        : (isDone ? scheme.onSurfaceVariant : null),
                  ),
                ),
                Text(
                  formatClockMinutes(end),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 14,
            child: Column(
              children: [
                const SizedBox(height: 7),
                Container(
                  width: isOngoing ? 11 : 9,
                  height: isOngoing ? 11 : 9,
                  decoration: BoxDecoration(
                    color: isOngoing
                        ? swatch.accent
                        : (isDone
                              ? scheme.outlineVariant
                              : swatch.accent.withValues(alpha: 0.35)),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDone ? scheme.outlineVariant : swatch.accent,
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: swatch
                    .fill(brightness)
                    .withValues(alpha: isDone ? 0.52 : 0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: swatch.accent.withValues(
                    alpha: isOngoing ? 0.75 : 0.22,
                  ),
                  width: isOngoing ? 1.4 : 0.9,
                ),
              ),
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
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: swatch.ink(brightness),
                            decoration: course.cancelled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: swatch.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${course.startSection}-${course.endSection}节',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: swatch.ink(brightness),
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
                          Icons.location_on_outlined,
                          size: 13,
                          color: swatch.ink(brightness).withValues(alpha: 0.78),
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
                              fontSize: 12,
                              color: swatch
                                  .ink(brightness)
                                  .withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ] else if (course.teacher.isNotEmpty)
                        Text(
                          course.teacher,
                          style: TextStyle(
                            fontSize: 12,
                            color: swatch
                                .ink(brightness)
                                .withValues(alpha: 0.8),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoRow(
    BuildContext context,
    AppController controller,
    List<Course> tomorrowCourses,
  ) {
    final elec = controller.electricity;
    final latest = elec.latest;
    final daysLeft = elec.estimatedDaysLeft(now: _now);
    final scheme = Theme.of(context).colorScheme;
    final isLow = elec.isLow;
    final kwhRatio = latest == null ? 0.0 : (latest.kwh / 100.0).clamp(0.06, 1.0);

    final nextEvents = ZutAcademicCalendar.officialEvents
        .where((e) => e.daysUntil(_now) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final nextEv = nextEvents.isEmpty ? null : nextEvents.first;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: GlassCard(
            enableBlur: controller.glassEffect,
            padding: const EdgeInsets.all(16),
            onTap: widget.onOpenElectricity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: isLow ? scheme.error : scheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        elec.roomNo.isEmpty ? '宿舍电量' : elec.roomLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      latest == null ? '--' : latest.kwh.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: isLow ? scheme.error : scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '度',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: kwhRatio,
                    minHeight: 5,
                    backgroundColor: scheme.outlineVariant.withValues(
                      alpha: 0.35,
                    ),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isLow ? scheme.error : scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  daysLeft == null
                      ? '点击记一笔电量'
                      : '预计可用约 ${daysLeft.toStringAsFixed(0)} 天',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GlassCard(
            enableBlur: controller.glassEffect,
            padding: const EdgeInsets.all(16),
            onTap: widget.onOpenWeek,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wb_twilight_rounded,
                      size: 17,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '明日 · ${tomorrowCourses.length} 节',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (tomorrowCourses.isEmpty)
                  Text(
                    '明天全天无课',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  )
                else
                  for (final c in tomorrowCourses.take(2))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${c.startSection}-${c.endSection}节 ${c.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                const SizedBox(height: 6),
                if (nextEv != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '距${nextEv.title} ${nextEv.daysUntil(_now)} 天',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCatStrip(BuildContext context, AppController controller) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      enableBlur: controller.glassEffect,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: () => _tapCat(controller),
      child: Row(
        children: [
          Icon(Icons.pets_rounded, size: 18, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              controller.catMessage,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            '摸摸 ${controller.catPets}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrangeCatPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fur = Paint()..color = const Color(0xFFF3A259);
    final innerEar = Paint()..color = const Color(0xFFFFCFB0);
    final stripe = Paint()
      ..color = const Color(0xFFC86F28)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final eye = Paint()..color = const Color(0xFF362216);

    final leftEar = Path()
      ..moveTo(w * 0.16, h * 0.38)
      ..lineTo(w * 0.22, h * 0.08)
      ..lineTo(w * 0.42, h * 0.26)
      ..close();
    final rightEar = Path()
      ..moveTo(w * 0.84, h * 0.38)
      ..lineTo(w * 0.78, h * 0.08)
      ..lineTo(w * 0.58, h * 0.26)
      ..close();
    canvas.drawPath(leftEar, fur);
    canvas.drawPath(rightEar, fur);

    final innerL = Path()
      ..moveTo(w * 0.21, h * 0.32)
      ..lineTo(w * 0.24, h * 0.15)
      ..lineTo(w * 0.36, h * 0.26)
      ..close();
    final innerR = Path()
      ..moveTo(w * 0.79, h * 0.32)
      ..lineTo(w * 0.76, h * 0.15)
      ..lineTo(w * 0.64, h * 0.26)
      ..close();
    canvas.drawPath(innerL, innerEar);
    canvas.drawPath(innerR, innerEar);

    canvas.drawOval(Rect.fromLTWH(w * 0.1, h * 0.22, w * 0.8, h * 0.7), fur);
    canvas.drawLine(Offset(w * 0.5, h * 0.25), Offset(w * 0.5, h * 0.38), stripe);
    canvas.drawLine(
      Offset(w * 0.41, h * 0.27),
      Offset(w * 0.44, h * 0.37),
      stripe,
    );
    canvas.drawLine(
      Offset(w * 0.59, h * 0.27),
      Offset(w * 0.56, h * 0.37),
      stripe,
    );

    canvas.drawCircle(Offset(w * 0.36, h * 0.54), w * 0.055, eye);
    canvas.drawCircle(Offset(w * 0.64, h * 0.54), w * 0.055, eye);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.63),
      w * 0.04,
      Paint()..color = const Color(0xFFE07070),
    );
    final smile = Paint()
      ..color = const Color(0xFF362216)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.45, h * 0.67),
        width: w * 0.12,
        height: h * 0.09,
      ),
      0,
      3.14,
      false,
      smile,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.55, h * 0.67),
        width: w * 0.12,
        height: h * 0.09,
      ),
      0,
      3.14,
      false,
      smile,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
