import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';
import '../../data/zut_jw_parser.dart';
import '../../data/zut_jw_webview.dart';
import '../../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import 'schedule_poster_sheet.dart';
import 'semester_stats_screen.dart';

class _SlotGroup {
  const _SlotGroup({
    required this.primary,
    required this.all,
    required this.isCurrentWeek,
  });

  final Course primary;
  final List<Course> all;
  final bool isCurrentWeek;

  int get extraCount => all.length - 1;
}

class WeekScheduleScreen extends StatefulWidget {
  const WeekScheduleScreen({super.key});

  @override
  State<WeekScheduleScreen> createState() => _WeekScheduleScreenState();
}

class _WeekScheduleScreenState extends State<WeekScheduleScreen> {
  static const int _maxWeeks = 20;
  late PageController _pageController;
  int _selectedWeek = 1;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final initial = context.read<AppController>().currentWeek.clamp(
        1,
        _maxWeeks,
      );
      _selectedWeek = initial;
      _pageController = PageController(initialPage: initial - 1);
      _initialized = true;
    }
  }

  @override
  void dispose() {
    if (_initialized) _pageController.dispose();
    super.dispose();
  }

  void _jumpToWeek(int week) {
    final target = week.clamp(1, _maxWeeks);
    setState(() => _selectedWeek = target);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        target - 1,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final currentWeek = controller.currentWeek.clamp(1, _maxWeeks);
    final scheme = Theme.of(context).colorScheme;
    final weekStart = ZutAcademicCalendar.dateForWeekDay(
      controller.semesterStart,
      _selectedWeek,
      1,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Minimalist Sleepy/iOS custom header (zero crowded AppBar!)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _pickWeek(context, _selectedWeek, currentWeek),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '第 $_selectedWeek 周',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              '${weekStart.month}月 · ${controller.campus.label}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (_selectedWeek != currentWeek) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _jumpToWeek(currentWeek),
                                child: Text(
                                  '回第$currentWeek周',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  _HeaderPillButton(
                    icon: Icons.download_rounded,
                    label: '导入',
                    onTap: () => _openJwImport(context, controller),
                  ),
                  const SizedBox(width: 8),
                  _HeaderPillButton(
                    icon: Icons.auto_awesome_outlined,
                    label: '美化',
                    onTap: () => _openAppearanceSheet(context, controller),
                  ),
                  const SizedBox(width: 4),
                  PopupMenuButton<String>(
                    tooltip: '更多',
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      color: scheme.onSurface,
                    ),
                    onSelected: (value) {
                      if (value == 'poster') {
                        _openPosterSheet(context, controller);
                      } else if (value == 'tools') {
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SemesterToolsScreen(),
                          ),
                        );
                      } else if (value == 'swaps') {
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const SemesterToolsScreen(initialTab: 1),
                          ),
                        );
                      } else if (value == 'add') {
                        _openCourseEditor(context, controller);
                      } else if (value == 'paste') {
                        _openPasteImportDialog(context, controller);
                      } else if (value == 'ics') {
                        _exportIcsDialog(context, controller);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'tools',
                        child: Text('学期统计与多学期存档'),
                      ),
                      PopupMenuItem(
                        value: 'swaps',
                        child: Text('法定调休与补课管理'),
                      ),
                      PopupMenuItem(
                        value: 'poster',
                        child: Text('生成高清锁屏 / 周课表图'),
                      ),
                      PopupMenuItem(value: 'add', child: Text('手动添加课程')),
                      PopupMenuItem(
                        value: 'paste',
                        child: Text('粘贴导入 (WakeUp CSV / JSON)'),
                      ),
                      PopupMenuItem(
                        value: 'ics',
                        child: Text('导出学期日历 (.ics)'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _maxWeeks,
                onPageChanged: (index) =>
                    setState(() => _selectedWeek = index + 1),
                itemBuilder: (context, index) {
                  final week = index + 1;
                  return _WeekGridPage(
                    week: week,
                    currentWeek: currentWeek,
                    controller: controller,
                    onTapGroup: (group) =>
                        _handleGroupTap(context, controller, group),
                    onTapEmptyCell: (day, section) => _openCourseEditor(
                      context,
                      controller,
                      presetDay: day,
                      presetSection: section,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleGroupTap(
    BuildContext context,
    AppController controller,
    _SlotGroup group,
  ) async {
    if (group.all.length == 1) {
      await _showCourseSheet(context, controller, group.primary);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '该时段共有 ${group.all.length} 门课程',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (final c in group.all)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: ZutAppTheme.courseBar(c.colorIndex),
                    child: Text(
                      c.occursInWeek(_selectedWeek) ? '本' : '非',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Text(
                    c.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${c.weeksLabel} · ${c.startSection}-${c.endSection}节${c.room.isEmpty ? "" : " · ${c.room}"}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showCourseSheet(context, controller, c);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPosterSheet(
    BuildContext context,
    AppController controller,
  ) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SchedulePosterScreen(
          week: _selectedWeek,
          controller: controller,
        ),
      ),
    );
  }

  Future<void> _openAppearanceSheet(
    BuildContext context,
    AppController controller,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => Consumer<AppController>(
        builder: (ctx, ctrl, _) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      '课表美化工作室',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openPosterSheet(context, ctrl);
                      },
                      icon: const Icon(Icons.wallpaper_rounded, size: 17),
                      label: const Text('生成锁屏图'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '内置美学背景（开箱即换）',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in ZutBackdropPreset.values)
                      ChoiceChip(
                        label: Text(preset.label),
                        selected: ctrl.backdropPreset == preset,
                        onSelected: (_) => ctrl.setBackdropPreset(preset),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _SliderRow(
                  label: '格子高度',
                  valueText: '${ctrl.gridRowHeight.round()}',
                  value: ctrl.gridRowHeight,
                  min: 54,
                  max: 86,
                  onChanged: (v) => ctrl.updateAppearance(gridRowHeight: v),
                ),
                _SliderRow(
                  label: '卡片圆角',
                  valueText: '${ctrl.gridCardRadius.round()}',
                  value: ctrl.gridCardRadius,
                  min: 8,
                  max: 20,
                  onChanged: (v) => ctrl.updateAppearance(gridCardRadius: v),
                ),
                _SliderRow(
                  label: '卡片透明',
                  valueText: '${(ctrl.gridCardOpacity * 100).round()}%',
                  value: ctrl.gridCardOpacity,
                  min: 0.65,
                  max: 1.0,
                  onChanged: (v) => ctrl.updateAppearance(gridCardOpacity: v),
                ),
                if (ctrl.wallpaperPath != null)
                  _SliderRow(
                    label: '相册模糊',
                    valueText: ctrl.wallpaperBlur.toStringAsFixed(0),
                    value: ctrl.wallpaperBlur,
                    min: 0,
                    max: 20,
                    onChanged: (v) => ctrl.updateAppearance(wallpaperBlur: v),
                  ),
                const Divider(height: 16),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('强制显示周六周日（关闭时无周末课自动宽屏显示周一至周五）'),
                  value: ctrl.showWeekend,
                  onChanged: (v) => ctrl.updateAppearance(showWeekend: v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('显示非本周课程（灰显提醒实验/单双周课）'),
                  value: ctrl.showNonCurrentWeek,
                  onChanged: (v) =>
                      ctrl.updateAppearance(showNonCurrentWeek: v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('磨砂玻璃通透效果'),
                  value: ctrl.glassEffect,
                  onChanged: (v) => ctrl.updateAppearance(glassEffect: v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openJwImport(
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
          SnackBar(content: Text('已成功导入 ${imported.length} 条中工教务课程！')),
        );
      }
    }
  }

  Future<void> _pickWeek(
    BuildContext context,
    int currentSelected,
    int actualWeek,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '选择周次（当前第 $actualWeek 周 · 也可左右滑动切周）',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var w = 1; w <= _maxWeeks; w++)
                    ChoiceChip(
                      label: Text(w == actualWeek ? '第$w周·本' : '第$w周'),
                      selected: w == currentSelected,
                      onSelected: (_) {
                        Navigator.pop(ctx);
                        _jumpToWeek(w);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCourseSheet(
    BuildContext context,
    AppController controller,
    Course course,
  ) async {
    final swatch = ZutAppTheme.swatchOf(course.colorIndex);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 24,
                    decoration: BoxDecoration(
                      color: swatch.accent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      course.name,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _DetailRow(
                icon: Icons.access_time_rounded,
                text:
                    '${weekdayFullNames[course.dayOfWeek - 1]} 第${course.startSection}-${course.endSection}节 (${course.timeRangeFor(controller.bells)})',
              ),
              _DetailRow(
                icon: Icons.room_outlined,
                text: course.room.isEmpty ? '教室未填写' : course.room,
              ),
              _DetailRow(
                icon: Icons.person_outline_rounded,
                text: course.teacher.isEmpty ? '教师未填写' : course.teacher,
              ),
              _DetailRow(
                icon: Icons.date_range_outlined,
                text: course.weeksLabel,
              ),
              if (course.note.isNotEmpty)
                _DetailRow(icon: Icons.notes_rounded, text: course.note),
              const SizedBox(height: 16),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      await controller.upsertCourse(
                        course.copyWith(cancelled: !course.cancelled),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: Icon(
                      course.cancelled
                          ? Icons.restore_rounded
                          : Icons.event_busy_outlined,
                    ),
                    label: Text(course.cancelled ? '恢复上课' : '标记停课'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openCourseEditor(context, controller, editing: course);
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('编辑'),
                  ),
                  const Spacer(),
                  IconButton(
                    color: Theme.of(context).colorScheme.error,
                    onPressed: () async {
                      await controller.deleteCourse(course.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCourseEditor(
    BuildContext context,
    AppController controller, {
    Course? editing,
    int? presetDay,
    int? presetSection,
  }) async {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final roomCtrl = TextEditingController(text: editing?.room ?? '');
    final teacherCtrl = TextEditingController(text: editing?.teacher ?? '');
    final weeksCtrl = TextEditingController(
      text: editing == null ? '1-16周' : editing.weeksLabel,
    );
    final noteCtrl = TextEditingController(text: editing?.note ?? '');
    var day = editing?.dayOfWeek ?? presetDay ?? 1;
    var start = editing?.startSection ?? presetSection ?? 1;
    var end = editing?.endSection ?? (start + 1).clamp(1, 10);
    var colorIndex =
        editing?.colorIndex ??
        (controller.courses.length % ZutAppTheme.morandiSwatches.length);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(editing == null ? '添加课程' : '编辑课程'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: '课程名称 *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(
                    labelText: '上课地点（如 3号教学组团 302）',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: teacherCtrl,
                  decoration: const InputDecoration(labelText: '任课教师'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: day,
                        decoration: const InputDecoration(labelText: '星期'),
                        items: [
                          for (var d = 1; d <= 7; d++)
                            DropdownMenuItem(
                              value: d,
                              child: Text(weekdayFullNames[d - 1]),
                            ),
                        ],
                        onChanged: (v) => setLocal(() => day = v ?? 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: start,
                        decoration: const InputDecoration(labelText: '开始节'),
                        items: [
                          for (var s = 1; s <= 10; s++)
                            DropdownMenuItem(value: s, child: Text('第$s节')),
                        ],
                        onChanged: (v) {
                          setLocal(() {
                            start = v ?? 1;
                            if (end < start) end = start;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: end,
                        decoration: const InputDecoration(labelText: '结束节'),
                        items: [
                          for (var s = start; s <= 10; s++)
                            DropdownMenuItem(value: s, child: Text('第$s节')),
                        ],
                        onChanged: (v) => setLocal(() => end = v ?? start),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: weeksCtrl,
                  decoration: const InputDecoration(
                    labelText: '周次（如 1-16周 / 1-15单周）',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: '备注'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < ZutAppTheme.morandiSwatches.length; i++)
                      GestureDetector(
                        onTap: () => setLocal(() => colorIndex = i),
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: ZutAppTheme.courseBar(i),
                          child: colorIndex == i
                              ? const Icon(
                                  Icons.check,
                                  size: 14,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final parsedWeeks = ZutJwParser.parseWeeksExpression(
                  weeksCtrl.text,
                );
                final course = Course(
                  id:
                      editing?.id ??
                      'c_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  teacher: teacherCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  dayOfWeek: day,
                  startSection: start,
                  endSection: end,
                  weeks: parsedWeeks.isEmpty
                      ? List<int>.generate(16, (i) => i + 1)
                      : parsedWeeks,
                  note: noteCtrl.text.trim(),
                  colorIndex: colorIndex,
                  cancelled: editing?.cancelled ?? false,
                );
                await controller.upsertCourse(course);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPasteImportDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final textCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('粘贴导入课表'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '支持中工金智 JSON 或 WakeUp CSV（课程名称,星期,开始节,结束节,老师,地点,周数）',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: textCtrl,
              maxLines: 7,
              decoration: const InputDecoration(hintText: '在此粘贴 JSON 或 CSV...'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = textCtrl.text.trim();
              if (raw.isEmpty) return;
              try {
                final courses = raw.startsWith('{') || raw.startsWith('[')
                    ? ZutJwParser.parseWiseduJson(raw)
                    : ZutJwParser.parseWakeUpCsv(raw);
                if (courses.isEmpty) {
                  throw const FormatException('未解析到有效课程');
                }
                await controller.replaceCourses(courses);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('成功导入 ${courses.length} 门课程')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('导入失败：$e')));
                }
              }
            },
            child: const Text('解析导入'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportIcsDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final ics = ZutJwParser.exportIcs(
      courses: controller.courses,
      bells: controller.bells,
      semesterStart: controller.semesterStart,
      calendarName: '中原工学院课表 (${controller.campus.label})',
    );
    await Clipboard.setData(ClipboardData(text: ics));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已生成标准 .ics 日历内容并复制到剪贴板，保存为 .ics 文件即可导入系统日历'),
        ),
      );
    }
  }
}

class _HeaderPillButton extends StatelessWidget {
  const _HeaderPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      radius: 16,
      blur: 10,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekGridPage extends StatelessWidget {
  const _WeekGridPage({
    required this.week,
    required this.currentWeek,
    required this.controller,
    required this.onTapGroup,
    required this.onTapEmptyCell,
  });

  final int week;
  final int currentWeek;
  final AppController controller;
  final ValueChanged<_SlotGroup> onTapGroup;
  final void Function(int day, int section) onTapEmptyCell;

  List<_SlotGroup> _buildSlotGroups(int dayCount) {
    final visible = controller.courses
        .where(
          (c) =>
              c.dayOfWeek <= dayCount &&
              (c.occursInWeek(week) || controller.showNonCurrentWeek),
        )
        .toList();

    visible.sort((a, b) {
      final aCur = a.occursInWeek(week) && !a.cancelled ? 0 : 1;
      final bCur = b.occursInWeek(week) && !b.cancelled ? 0 : 1;
      if (aCur != bCur) return aCur.compareTo(bCur);
      final d = a.dayOfWeek.compareTo(b.dayOfWeek);
      if (d != 0) return d;
      return a.startSection.compareTo(b.startSection);
    });

    final groups = <_SlotGroup>[];
    final used = <String>{};
    for (final c in visible) {
      if (used.contains(c.id)) continue;
      final bucket = <Course>[c];
      used.add(c.id);
      for (final other in visible) {
        if (used.contains(other.id)) continue;
        if (other.dayOfWeek == c.dayOfWeek &&
            other.startSection <= c.endSection &&
            other.endSection >= c.startSection) {
          bucket.add(other);
          used.add(other.id);
        }
      }
      groups.add(
        _SlotGroup(
          primary: bucket.first,
          all: bucket,
          isCurrentWeek: bucket.first.occursInWeek(week),
        ),
      );
    }
    return groups;
  }

  double? _currentTimeOffset(double rowHeight) {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final bells = controller.bells;
    if (bells.isEmpty) return null;
    if (nowMin < bells.first.startMinutes || nowMin > bells.last.endMinutes) {
      return null;
    }
    for (var i = 0; i < bells.length; i++) {
      final b = bells[i];
      if (nowMin >= b.startMinutes && nowMin <= b.endMinutes) {
        final frac =
            (nowMin - b.startMinutes) / (b.endMinutes - b.startMinutes);
        return (i + frac) * rowHeight;
      }
      if (i + 1 < bells.length &&
          nowMin > b.endMinutes &&
          nowMin < bells[i + 1].startMinutes) {
        return (i + 1) * rowHeight;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final hasWeekendCourses = controller.courses.any(
      (c) =>
          c.dayOfWeek >= 6 &&
          (c.occursInWeek(week) || controller.showNonCurrentWeek),
    );
    // Smart wide 5-day grid when Sat/Sun are empty (unless user explicitly forces weekend)
    final dayCount = (hasWeekendCourses || controller.showWeekend) ? 7 : 5;
    final rowHeight = controller.gridRowHeight;
    final cardRadius = controller.gridCardRadius;
    final cardOpacity = controller.gridCardOpacity;
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final groups = _buildSlotGroups(dayCount);
    final timeLineY = week == currentWeek
        ? _currentTimeOffset(rowHeight)
        : null;

    return Column(
      children: [
        // Crisp minimalist weekday bar
        Padding(
          padding: const EdgeInsets.fromLTRB(44, 2, 10, 8),
          child: Row(
            children: [
              for (var day = 1; day <= dayCount; day++)
                Expanded(
                  child: _DayHeaderCell(
                    dayOfWeek: day,
                    date: ZutAcademicCalendar.dateForWeekDay(
                      controller.semesterStart,
                      week,
                      day,
                    ),
                    isToday: week == currentWeek && now.weekday == day,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(6, 0, 10, 102),
            child: SizedBox(
              height: rowHeight * 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 38,
                    child: Column(
                      children: [
                        for (var s = 1; s <= 10; s++)
                          SizedBox(
                            height: rowHeight,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$s',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.78,
                                    ),
                                  ),
                                ),
                                Text(
                                  controller.bells
                                      .firstWhere(
                                        (b) => b.section == s,
                                        orElse: () => controller.bells.first,
                                      )
                                      .startText,
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    color: scheme.onSurfaceVariant.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final colW = constraints.maxWidth / dayCount;
                        return Stack(
                          children: [
                            // Today subtle luminous column tint
                            if (week == currentWeek && now.weekday <= dayCount)
                              Positioned(
                                left: (now.weekday - 1) * colW,
                                top: 0,
                                width: colW,
                                height: rowHeight * 10,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: scheme.primary.withValues(
                                      alpha: isDark ? 0.08 : 0.04,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            for (var r = 0; r < 10; r++)
                              Positioned(
                                top: r * rowHeight,
                                left: 0,
                                right: 0,
                                height: rowHeight,
                                child: Row(
                                  children: [
                                    for (var d = 1; d <= dayCount; d++)
                                      Expanded(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.translucent,
                                          onLongPress: () =>
                                              onTapEmptyCell(d, r + 1),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              border: Border(
                                                top: BorderSide(
                                                  color: scheme.outlineVariant
                                                      .withValues(
                                                        alpha: r % 2 == 0
                                                            ? 0.22
                                                            : 0.08,
                                                      ),
                                                  width: 0.7,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            for (final group in groups)
                              _buildCourseTile(
                                context,
                                group: group,
                                colW: colW,
                                rowHeight: rowHeight,
                                cardRadius: cardRadius,
                                cardOpacity: cardOpacity,
                                brightness: brightness,
                                isWide: dayCount == 5,
                              ),
                            if (timeLineY != null && now.weekday <= dayCount)
                              Positioned(
                                left: (now.weekday - 1) * colW,
                                top: timeLineY - 3,
                                width: colW,
                                child: IgnorePointer(
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: scheme.primary,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: scheme.primary.withValues(
                                                alpha: 0.8,
                                              ),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          height: 1.8,
                                          decoration: BoxDecoration(
                                            color: scheme.primary.withValues(
                                              alpha: 0.9,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: scheme.primary
                                                    .withValues(alpha: 0.55),
                                                blurRadius: 6,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCourseTile(
    BuildContext context, {
    required _SlotGroup group,
    required double colW,
    required double rowHeight,
    required double cardRadius,
    required double cardOpacity,
    required Brightness brightness,
    required bool isWide,
  }) {
    final c = group.primary;
    final swatch = ZutAppTheme.swatchOf(c.colorIndex);
    final isGhost = !group.isCurrentWeek;
    final scheme = Theme.of(context).colorScheme;
    final isDark = brightness == Brightness.dark;

    final ink = isGhost
        ? scheme.onSurfaceVariant.withValues(alpha: 0.62)
        : swatch.ink(brightness);

    return Positioned(
      left: (c.dayOfWeek - 1) * colW + 2,
      top: (c.startSection - 1) * rowHeight + 2,
      width: colW - 4,
      height: c.span * rowHeight - 4,
      child: GestureDetector(
        onTap: () => onTapGroup(group),
        child: Container(
          decoration: BoxDecoration(
            color: isGhost
                ? (isDark ? const Color(0xFF1E232C) : Colors.white).withValues(
                    alpha: 0.52,
                  )
                : null,
            gradient: isGhost
                ? null
                : LinearGradient(
                    colors: [
                      swatch.fill(brightness).withValues(alpha: cardOpacity),
                      swatch.fillEnd(brightness).withValues(alpha: cardOpacity),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(
              color: isGhost
                  ? scheme.outlineVariant.withValues(alpha: 0.35)
                  : (isDark
                        ? swatch.accent.withValues(alpha: 0.42)
                        : Colors.white.withValues(alpha: 0.72)),
              width: isDark ? 0.95 : 0.9,
            ),
            boxShadow: isGhost
                ? null
                : [
                    BoxShadow(
                      color: swatch.accent.withValues(
                        alpha: isDark ? 0.20 : 0.12,
                      ),
                      blurRadius: isDark ? 14 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Stack(
            children: [
              if (!isGhost && isDark)
                Positioned(
                  left: 0,
                  top: 6,
                  bottom: 6,
                  width: 2.6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: swatch.accent,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: swatch.accent.withValues(alpha: 0.75),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 6.5 : 4.5,
                  vertical: 5.5,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isGhost)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '非本周',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.72,
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        c.name,
                        maxLines: c.span >= 2 ? 4 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isWide ? 11.5 : 10.5,
                          fontWeight: FontWeight.w800,
                          height: 1.22,
                          letterSpacing: -0.2,
                          color: ink,
                          decoration: c.cancelled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    if (c.room.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (isDark ? Colors.black : Colors.white)
                              .withValues(alpha: isGhost ? 0.25 : 0.45),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          c.room,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isWide ? 9.5 : 8.5,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                            color: ink.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (group.extraCount > 0)
                Positioned(
                  right: 3.5,
                  top: 3.5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: swatch.accent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '+${group.extraCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayHeaderCell extends StatelessWidget {
  const _DayHeaderCell({
    required this.dayOfWeek,
    required this.date,
    required this.isToday,
  });

  final int dayOfWeek;
  final DateTime date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          weekdayShortNames[dayOfWeek - 1],
          style: TextStyle(
            fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
            fontSize: 11.5,
            color: isToday ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 28,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isToday ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: isToday
                ? [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.52),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
              color: isToday ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(label, style: const TextStyle(fontSize: 13)),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 38,
          child: Text(
            valueText,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
