import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/state/app_controller.dart';
import '../../theme/app_theme.dart';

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
    if (h < 11) return '早安，中工人';
    if (h < 14) return '中午好';
    if (h < 18) return '下午好';
    return '晚上好';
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

    final modules = <String, Widget>{
      'countdown': _buildCountdownCard(context, status, todayCourses.length),
      'today_classes': _buildTodayClassesCard(
        context,
        controller,
        todayCourses,
      ),
      'electricity': _buildElectricityCard(context, controller),
      if (controller.showCat) 'cat': _buildCampusCatCard(context, controller),
      'tomorrow': _buildTomorrowCard(context, controller, tomorrowCourses),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() => _now = DateTime.now());
            await controller.refreshWeather();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              _buildHeader(context, controller, week),
              const SizedBox(height: 14),
              if (controller.weather != null) ...[
                _buildWeatherStrip(context, controller),
                const SizedBox(height: 14),
              ],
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

  Widget _buildHeader(
    BuildContext context,
    AppController controller,
    int week,
  ) {
    final theme = Theme.of(context);
    final dateStr = DateFormat('M月d日').format(_now);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$dateStr · ${weekdayFullNames[_now.weekday - 1]} · 第 $week 周',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ActionChip(
          avatar: const Icon(Icons.location_on_outlined, size: 16),
          label: Text(controller.campus.label),
          onPressed: widget.onOpenWeek,
        ),
      ],
    );
  }

  Widget _buildWeatherStrip(BuildContext context, AppController controller) {
    final w = controller.weather!;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                w.weatherCode >= 51
                    ? Icons.umbrella_rounded
                    : Icons.wb_sunny_outlined,
                size: 20,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${w.campus.label} · ${w.description} ${w.temperature.toStringAsFixed(0)}°C',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    w.advice,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownCard(
    BuildContext context,
    LiveClassStatus status,
    int totalToday,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            scheme.primary.withValues(alpha: 0.78),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  switch (status.phase) {
                    ClassPhase.ongoing => '上课进行中',
                    ClassPhase.upcoming => '下一节提醒',
                    ClassPhase.finished => '今日已完结',
                    ClassPhase.empty => '今日自由安排',
                  },
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '今日共 $totalToday 门课',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            status.headline,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            status.detail,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 13.5,
            ),
          ),
          if (status.phase == ClassPhase.ongoing) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: status.progress,
                minHeight: 7,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTodayClassesCard(
    BuildContext context,
    AppController controller,
    List<Course> todayCourses,
  ) {
    final brightness = Theme.of(context).brightness;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.schedule_rounded, size: 19),
                const SizedBox(width: 8),
                const Text(
                  '今日课程',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton(
                  onPressed: widget.onOpenWeek,
                  child: const Text('查看周课表'),
                ),
              ],
            ),
            if (todayCourses.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Center(child: Text('今天没有排课，好好休息或去自习吧~')),
              )
            else
              for (final course in todayCourses)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ZutAppTheme.courseFill(course.colorIndex, brightness),
                    borderRadius: BorderRadius.circular(14),
                    border: Border(
                      left: BorderSide(
                        color: ZutAppTheme.courseBar(course.colorIndex),
                        width: 4,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 68,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${course.startSection}-${course.endSection}节',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              course.timeRangeFor(controller.bells).split('-').first,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              course.cancelled
                                  ? '${course.name}（已停课）'
                                  : course.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                decoration: course.cancelled
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (course.room.isNotEmpty) course.room,
                                if (course.teacher.isNotEmpty) course.teacher,
                              ].join(' · '),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildElectricityCard(BuildContext context, AppController controller) {
    final elec = controller.electricity;
    final latest = elec.latest;
    final daysLeft = elec.estimatedDaysLeft(now: _now);
    final scheme = Theme.of(context).colorScheme;
    final isLow = elec.isLow;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: widget.onOpenElectricity,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isLow
                      ? scheme.errorContainer
                      : scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  size: 26,
                  color: isLow ? scheme.error : scheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '宿舍电量 · ${elec.roomLabel}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (isLow) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.error,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              '电量偏低',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      daysLeft == null
                          ? '点击记录电量或配置易校园接口'
                          : '预计还可用约 ${daysLeft.toStringAsFixed(0)} 天（近7天日均 ${(elec.averageDailyUsage(days: 7, now: _now) ?? 0).toStringAsFixed(1)} 度）',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                latest == null ? '--' : '${latest.kwh.toStringAsFixed(1)}度',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: isLow ? scheme.error : scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCampusCatCard(BuildContext context, AppController controller) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: controller.petCat,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: CustomPaint(painter: _OrangeCatPainter()),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          '龙湖小橘猫',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '已被摸 ${controller.catPets} 次',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      controller.catMessage,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.pets_rounded, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTomorrowCard(
    BuildContext context,
    AppController controller,
    List<Course> tomorrowCourses,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.wb_twilight_rounded, size: 19),
                const SizedBox(width: 8),
                Text(
                  '明日预告（${tomorrowCourses.length} 节）',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (tomorrowCourses.isEmpty)
              const Text('明天全天无课，可以睡个懒觉！')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in tomorrowCourses)
                    Chip(
                      label: Text(
                        '${c.startSection}-${c.endSection}节 ${c.name}',
                        style: const TextStyle(fontSize: 12),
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

class _OrangeCatPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fur = Paint()..color = const Color(0xFFF39C4A);
    final innerEar = Paint()..color = const Color(0xFFFFC59B);
    final stripe = Paint()
      ..color = const Color(0xFFC76B1E)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final eye = Paint()..color = const Color(0xFF332014);

    // Ears
    final leftEar = Path()
      ..moveTo(w * 0.16, h * 0.36)
      ..lineTo(w * 0.22, h * 0.08)
      ..lineTo(w * 0.42, h * 0.25)
      ..close();
    final rightEar = Path()
      ..moveTo(w * 0.84, h * 0.36)
      ..lineTo(w * 0.78, h * 0.08)
      ..lineTo(w * 0.58, h * 0.25)
      ..close();
    canvas.drawPath(leftEar, fur);
    canvas.drawPath(rightEar, fur);

    final innerL = Path()
      ..moveTo(w * 0.21, h * 0.31)
      ..lineTo(w * 0.24, h * 0.15)
      ..lineTo(w * 0.36, h * 0.25)
      ..close();
    final innerR = Path()
      ..moveTo(w * 0.79, h * 0.31)
      ..lineTo(w * 0.76, h * 0.15)
      ..lineTo(w * 0.64, h * 0.25)
      ..close();
    canvas.drawPath(innerL, innerEar);
    canvas.drawPath(innerR, innerEar);

    // Head
    canvas.drawOval(
      Rect.fromLTWH(w * 0.1, h * 0.22, w * 0.8, h * 0.7),
      fur,
    );

    // Forehead tabby stripes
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

    // Eyes
    canvas.drawCircle(Offset(w * 0.36, h * 0.54), w * 0.055, eye);
    canvas.drawCircle(Offset(w * 0.64, h * 0.54), w * 0.055, eye);

    // Nose & smile
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.63),
      w * 0.04,
      Paint()..color = const Color(0xFFE06D6D),
    );
    final smile = Paint()
      ..color = const Color(0xFF332014)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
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
