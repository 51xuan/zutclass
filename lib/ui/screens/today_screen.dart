import 'dart:async';
import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/grade_model.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';
import '../../data/zut_jw_webview.dart';
import '../widgets/glass_card.dart';
import '../widgets/liquid_glass_archive.dart';
import 'global_search_sheet.dart';
import 'schedule_poster_sheet.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.onOpenElectricity,
    required this.onOpenWeek,
    required this.onOpenGrades,
    required this.onOpenPickups,
    required this.onOpenTasks,
  });

  final VoidCallback onOpenElectricity;
  final VoidCallback onOpenWeek;
  final VoidCallback onOpenGrades;
  final VoidCallback onOpenPickups;
  final VoidCallback onOpenTasks;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();
  late int _selectedDayIndex; // 0..6 for Mon..Sun

  @override
  void initState() {
    super.initState();
    _selectedDayIndex = (_now.weekday - 1).clamp(0, 6);
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _openQuickImport(
    BuildContext context,
    AppController controller,
  ) async {
    final imported = await Navigator.push<List<Course>>(
      context,
      MaterialPageRoute(
        builder: (_) => const ZutJwWebViewScreen(mode: ZutPortalMode.schedule),
      ),
    );
    if (imported != null && imported.isNotEmpty) {
      await controller.replaceCourses(imported);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已导入 ${imported.length} 门中工教务课程')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final week = controller.currentWeek;
    final todayDayIdx = (_now.weekday - 1).clamp(0, 6);
    final weekMonday = ZutAcademicCalendar.dateForWeekDay(
      controller.semesterStart,
      week,
      1,
    );

    // Resolve all 7 days of current week for the 3D Liquid Glass Folder Fan
    final dayDates = List<DateTime>.generate(
      7,
      (i) => weekMonday.add(Duration(days: i)),
    );
    final dayResolved = [
      for (final d in dayDates) controller.resolveDayCourses(d),
    ];

    final todayCourses = dayResolved[todayDayIdx].courses;
    final selectedDate = dayDates[_selectedDayIndex];
    final selectedResolved = dayResolved[_selectedDayIndex];
    final selectedCourses = selectedResolved.courses;
    final selectedAdjustment = selectedResolved.adjustment;

    final status = ScheduleAnalyzer.evaluate(
      todayCourses: todayCourses,
      bells: controller.bells,
      now: _now,
    );
    final nowMin = _now.hour * 60 + _now.minute;
    final finishedToday = todayCourses.where((c) {
      if (c.cancelled) return false;
      final (_, end) = c.minuteBoundsFor(controller.bells);
      return end <= nowMin;
    }).length;
    final todayCompletion = todayCourses.isEmpty
        ? 1.0
        : (finishedToday / todayCourses.length).clamp(0.0, 1.0);
    final liveDayProgress = status.phase == ClassPhase.ongoing
        ? ((finishedToday + status.progress) /
                  (todayCourses.isEmpty ? 1 : todayCourses.length))
              .clamp(0.0, 1.0)
        : todayCompletion;

    final semesterProgress = (week / 19.0).clamp(0.05, 1.0);
    final pendingTasks = controller.tasks.where((t) => !t.completed).length;
    final pendingPickups = controller.pickups.where((p) => !p.pickedUp).length;
    final totalBadge = pendingTasks + pendingPickups;

    final folderItems = <ArchiveFolderItem>[
      for (var i = 0; i < 7; i++)
        ArchiveFolderItem(
          shortLabel: weekdayFullNames[i],
          title: i == todayDayIdx
              ? '${weekdayFullNames[i]} · 今日'
              : '${weekdayFullNames[i]}档案',
          subtitle:
              '第$week周 · ${DateFormat('M月d日').format(dayDates[i])}'
              '${dayResolved[i].adjustment != null ? ' · 调休' : ''}',
          count: dayResolved[i].courses.length,
          metricText: i == todayDayIdx
              ? '${(liveDayProgress * 100).round()}'
              : '${dayResolved[i].courses.length}',
          metricSuffix: i == todayDayIdx ? '%' : '节',
          isToday: i == todayDayIdx,
        ),
    ];

    final w = controller.weather;
    final weatherLabel = w == null
        ? '天气'
        : '${w.temperature.toStringAsFixed(0)}° ${w.description}';

    final campusShort = controller.campus == ZutCampus.zhongyuan
        ? '中原'
        : (controller.campus == ZutCampus.hangkonggang ? '航空港' : '龙湖');
    final otherCampusShort = controller.campus == ZutCampus.zhongyuan
        ? '龙湖'
        : '中原';

    // Prepare Vernier timeline card content
    final nextEvents = [
      ...ZutAcademicCalendar.officialEvents,
      ...controller.customEvents,
    ].where((e) => e.daysUntil(_now) >= 0).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final nextEvent = nextEvents.isEmpty ? null : nextEvents.first;
    final upcomingExams = controller.exams
        .where((e) => (e.daysUntil(_now) ?? -1) >= 0)
        .toList()
      ..sort(
        (a, b) =>
            (a.startDate ?? DateTime(2099)).compareTo(b.startDate ?? DateTime(2099)),
      );
    final nextExam = upcomingExams.isEmpty ? null : upcomingExams.first;

    final bool showClassTimeline =
        status.phase == ClassPhase.ongoing ||
        status.phase == ClassPhase.upcoming;

    final String timelineHeadline;
    final String timelineDateMeta;
    final String timelinePhaseTag;
    final double timelineProgress;
    final String timelineStart;
    final String timelineMid;
    final String timelineEnd;
    final List<({double fraction, Color color})> timelineMilestones;

    if (showClassTimeline && status.course != null) {
      final c = status.course!;
      timelineHeadline = status.phase == ClassPhase.ongoing
          ? '剩 ${status.remainingMinutes} 分钟 · ${c.name}'
          : '${status.remainingMinutes} 分钟后 · ${c.name}';
      timelineDateMeta =
          '${c.timeRangeFor(controller.bells)}'
          '${c.room.isNotEmpty ? ' · ${c.room}' : ''}';
      timelinePhaseTag = status.phase == ClassPhase.ongoing ? '正在上课' : '即将上课';
      final dayStartMin = controller.bells.first.startMinutes;
      final dayEndMin = controller.bells.last.endMinutes;
      timelineProgress =
          ((nowMin - dayStartMin) / (dayEndMin - dayStartMin)).clamp(0.02, 0.98);
      timelineStart = controller.bells.first.startText;
      timelineMid = '14:00';
      timelineEnd = controller.bells.last.endText;
      const dotPalette = [
        Color(0xFFF5B841),
        Color(0xFF22E57A),
        Color(0xFF38BDF8),
        Color(0xFFFF5C5C),
        Color(0xFFC084FC),
      ];
      timelineMilestones = [
        for (var i = 0; i < todayCourses.length; i++)
          (
            fraction:
                ((todayCourses[i].minuteBoundsFor(controller.bells).$1 -
                            dayStartMin) /
                        (dayEndMin - dayStartMin))
                    .clamp(0.04, 0.96),
            color: dotPalette[i % dotPalette.length],
          ),
      ];
    } else if (nextExam != null) {
      final days = nextExam.daysUntil(_now) ?? 0;
      timelineHeadline = days == 0
          ? '今日考试 · ${nextExam.courseName}'
          : '$days 天后 · ${nextExam.courseName}';
      timelineDateMeta = nextExam.room.isNotEmpty
          ? '${nextExam.timeText} · ${nextExam.room}'
          : nextExam.timeText;
      timelinePhaseTag = '考前进度';
      timelineProgress = semesterProgress;
      timelineStart = '第1周';
      timelineMid = '第$week周';
      timelineEnd = '第19周';
      timelineMilestones = [
        (fraction: 0.05, color: const Color(0xFFF5B841)),
        (fraction: 0.45, color: const Color(0xFFFF5C5C)),
        (fraction: semesterProgress, color: const Color(0xFF22E57A)),
        (fraction: 0.88, color: const Color(0xFF38BDF8)),
        (fraction: 0.96, color: const Color(0xFFF5B841)),
      ];
    } else if (nextEvent != null) {
      final days = nextEvent.daysUntil(_now);
      timelineHeadline = days == 0
          ? '今日 · ${nextEvent.title}'
          : '$days 天 · ${nextEvent.title}';
      timelineDateMeta = DateFormat('yyyy/MM/dd').format(nextEvent.date);
      timelinePhaseTag = '当前进度';
      timelineProgress = semesterProgress;
      timelineStart = DateFormat('M月d日').format(controller.semesterStart);
      timelineMid = '第$week周';
      timelineEnd = DateFormat('M月d日').format(nextEvent.date);
      timelineMilestones = [
        (fraction: 0.04, color: const Color(0xFFF5B841)),
        (fraction: 0.32, color: const Color(0xFFFF4D4F)),
        (fraction: semesterProgress, color: const Color(0xFF22E57A)),
        (fraction: 0.78, color: const Color(0xFF38BDF8)),
        (fraction: 0.96, color: const Color(0xFFF5B841)),
      ];
    } else {
      timelineHeadline = '第 $week 周 · 学期进行中';
      timelineDateMeta = DateFormat('yyyy/MM/dd').format(_now);
      timelinePhaseTag = '当前进度';
      timelineProgress = semesterProgress;
      timelineStart = '第1周';
      timelineMid = '第$week周';
      timelineEnd = '第19周';
      timelineMilestones = [
        (fraction: 0.05, color: const Color(0xFFF5B841)),
        (fraction: semesterProgress, color: const Color(0xFF22E57A)),
        (fraction: 0.95, color: const Color(0xFF38BDF8)),
      ];
    }

    // Peeking cards inside the Emerald Archive Pocket
    final elec = controller.electricity;
    final elecMeta = elec.latest == null
        ? '点击录入'
        : '${elec.latest!.kwh.toStringAsFixed(1)} 度';
    final gpaSummary = GpaSummary.compute(controller.grades);
    final gpaMeta = controller.grades.isEmpty
        ? '教务导入'
        : 'GPA ${gpaSummary.weightedGpa.toStringAsFixed(2)}';
    final pickupMeta = pendingPickups == 0 ? '全部已取' : '$pendingPickups 件待取';

    final isViewingToday = _selectedDayIndex == todayDayIdx;
    final pocketProgress = isViewingToday
        ? liveDayProgress
        : (selectedCourses.isEmpty ? 1.0 : 0.65);
    final pocketStatusTag = isViewingToday
        ? (status.phase == ClassPhase.ongoing
              ? '进行中'
              : (status.phase == ClassPhase.finished || selectedCourses.isEmpty
                    ? '已完成'
                    : '待上课'))
        : '${selectedCourses.length} 节课';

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
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
            children: [
              // 1. Minimalist Obsidian Luxury Header
              ObsidianTopHeader(
                campusShort: campusShort,
                otherCampusShort: otherCampusShort,
                onToggleCampus: () {
                  final next = controller.campus == ZutCampus.zhongyuan
                      ? ZutCampus.longhu
                      : ZutCampus.zhongyuan;
                  controller.setCampus(next);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('已切换至 ${next.label} 作息时间')),
                  );
                },
                onOpenSearch: () {
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GlobalSearchScreen(),
                    ),
                  );
                },
                onOpenWeather: controller.refreshWeather,
                weatherLabel: weatherLabel,
                badgeCount: totalBadge,
                onOpenNotifications: widget.onOpenTasks,
              ),
              const SizedBox(height: 12),

              // 2. Floating Obsidian Action Capsule Track
              ObsidianActionCapsuleBar(
                actions: [
                  (
                    icon: Icons.download_rounded,
                    label: '导出海报',
                    onTap: () {
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SchedulePosterScreen(
                            week: week,
                            controller: controller,
                          ),
                        ),
                      );
                    },
                  ),
                  (
                    icon: Icons.insights_rounded,
                    label: '查成绩',
                    onTap: widget.onOpenGrades,
                  ),
                  (
                    icon: Icons.add_rounded,
                    label: '导课表',
                    onTap: () => _openQuickImport(context, controller),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 3. Signature 3D Curved Liquid Glass Folder Fan (Mon-Sun)
              GlassFolderArcCarousel(
                items: folderItems,
                selectedIndex: _selectedDayIndex,
                onSelectedChanged: (i) => setState(() => _selectedDayIndex = i),
                onOpenDetail: widget.onOpenWeek,
              ),
              const SizedBox(height: 14),

              // Statutory holiday/swap notice if active on selected day
              if (selectedAdjustment != null) ...[
                GlassCard(
                  enableBlur: controller.glassEffect,
                  emeraldGlow: true,
                  radius: 16,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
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
                          '${weekdayFullNames[_selectedDayIndex]}已应用调休：${selectedAdjustment.summary}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 4. Curved-Shoulder Obsidian Key Dates & Vernier Timeline Card
              FolderTimelineCard(
                sectionTitle: '关键节点',
                sectionSubtitle:
                    '中原工学院 · ${controller.campus.label} · 第$week周',
                headline: timelineHeadline,
                dateMeta: timelineDateMeta,
                activePhaseLabel: timelinePhaseTag,
                progress: timelineProgress,
                startLabel: timelineStart,
                midLabel: timelineMid,
                endLabel: timelineEnd,
                milestoneFractions: timelineMilestones,
                onTap: widget.onOpenWeek,
              ),
              const SizedBox(height: 14),

              // 5. Layered Emerald Liquid Glass Archive Pocket (Selected Day Courses)
              EmeraldArchivePocketCard(
                peekTabs: [
                  (
                    label: '电量',
                    meta: elecMeta,
                    onTap: widget.onOpenElectricity,
                  ),
                  (
                    label: '取件',
                    meta: pickupMeta,
                    onTap: widget.onOpenPickups,
                  ),
                  (
                    label: '学业档案',
                    meta: gpaMeta,
                    onTap: widget.onOpenGrades,
                  ),
                ],
                title: isViewingToday
                    ? '今日课程'
                    : '${weekdayFullNames[_selectedDayIndex]}课程',
                subtitle:
                    '${DateFormat('M月d日').format(selectedDate)} · 最近动态',
                progressLabel: selectedCourses.isEmpty
                    ? '本日自由安排 · 图书馆自习推荐'
                    : (isViewingToday
                          ? '已完成 $finishedToday / ${selectedCourses.length} 节课程'
                          : '共排课 ${selectedCourses.length} 节 · 点击查看完整周课表'),
                statusTag: pocketStatusTag,
                progress: pocketProgress,
                body: _buildPocketCourseList(
                  context,
                  controller,
                  selectedCourses,
                  isViewingToday: isViewingToday,
                  nowMin: nowMin,
                  activeCourseId: status.course?.id,
                ),
              ),

              if (controller.showCat) ...[
                const SizedBox(height: 12),
                _buildSubtleCatBar(context, controller),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPocketCourseList(
    BuildContext context,
    AppController controller,
    List<Course> courses, {
    required bool isViewingToday,
    required int nowMin,
    required String? activeCourseId,
  }) {
    if (courses.isEmpty) {
      return GestureDetector(
        onTap: widget.onOpenWeek,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.24),
              width: 0.85,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '本日暂无课程安排',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '可左右滑动上方 3D 玻璃档案查看其他工作日课表',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.74),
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

    return Column(
      children: [
        for (var i = 0; i < courses.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildPocketCourseRow(
            context,
            controller,
            courses[i],
            highlighted: isViewingToday
                ? courses[i].id == activeCourseId
                : i == courses.length - 1,
            isDone:
                isViewingToday &&
                !courses[i].cancelled &&
                nowMin >= courses[i].minuteBoundsFor(controller.bells).$2,
          ),
        ],
      ],
    );
  }

  Widget _buildPocketCourseRow(
    BuildContext context,
    AppController controller,
    Course course, {
    required bool highlighted,
    required bool isDone,
  }) {
    final (startMin, _) = course.minuteBoundsFor(controller.bells);
    final startClock = formatClockMinutes(startMin);
    final meta = [
      if (course.room.isNotEmpty) course.room,
      if (course.teacher.isNotEmpty) course.teacher,
      '${course.startSection}-${course.endSection}节',
    ].join(' · ');

    if (highlighted) {
      return GestureDetector(
        onTap: widget.onOpenWeek,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 0.9,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  '${course.startSection}-${course.endSection}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.cancelled
                          ? '${course.name}（停课）'
                          : course.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        decoration: course.cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  startClock,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: widget.onOpenWeek,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.20),
                  width: 0.75,
                ),
              ),
              child: Icon(
                isDone ? Icons.check_rounded : Icons.description_outlined,
                size: 16,
                color: Colors.white.withValues(alpha: isDone ? 0.65 : 0.92),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.cancelled ? '${course.name}（停课）' : course.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: isDone ? 0.62 : 0.96),
                      decoration: course.cancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.66),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              startClock,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.78),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubtleCatBar(BuildContext context, AppController controller) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      enableBlur: controller.glassEffect,
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: controller.petCat,
      child: Row(
        children: [
          Icon(Icons.pets_rounded, size: 15, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              controller.catMessage,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '摸摸 ${controller.catPets}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
