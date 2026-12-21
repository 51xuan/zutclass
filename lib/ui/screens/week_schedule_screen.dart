import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';
import '../../data/zut_jw_parser.dart';
import '../../data/zut_jw_webview.dart';
import '../../theme/app_theme.dart';

class WeekScheduleScreen extends StatefulWidget {
  const WeekScheduleScreen({super.key});

  @override
  State<WeekScheduleScreen> createState() => _WeekScheduleScreenState();
}

class _WeekScheduleScreenState extends State<WeekScheduleScreen> {
  int? _selectedWeek;
  static const double _rowHeight = 64;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final currentWeek = controller.currentWeek;
    final week = (_selectedWeek ?? currentWeek).clamp(1, 24);
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    final weekCourses = controller.courses
        .where((c) => c.occursInWeek(week))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: GestureDetector(
          onTap: () => _pickWeek(context, week, currentWeek),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '第 $week 周',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded),
              if (week != currentWeek)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: ActionChip(
                    label: const Text('本周', style: TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _selectedWeek = currentWeek),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: '中工教务一键导入',
            icon: const Icon(Icons.school_outlined),
            onPressed: () => _openJwImport(context, controller),
          ),
          PopupMenuButton<String>(
            tooltip: '更多导入/导出',
            onSelected: (value) {
              if (value == 'paste') {
                _openPasteImportDialog(context, controller);
              } else if (value == 'ics') {
                _exportIcsDialog(context, controller);
              } else if (value == 'add') {
                _openCourseEditor(context, controller);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'add', child: Text('手动添加课程')),
              PopupMenuItem(
                value: 'paste',
                child: Text('粘贴导入 (WakeUp CSV / 金智 JSON)'),
              ),
              PopupMenuItem(value: 'ics', child: Text('导出学期日历 (.ics)')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Weekday header strip
          Padding(
            padding: const EdgeInsets.fromLTRB(44, 2, 8, 6),
            child: Row(
              children: [
                for (var day = 1; day <= 7; day++)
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
              padding: const EdgeInsets.only(bottom: 92),
              child: SizedBox(
                height: _rowHeight * 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section time axis
                    SizedBox(
                      width: 44,
                      child: Column(
                        children: [
                          for (var s = 1; s <= 10; s++)
                            SizedBox(
                              height: _rowHeight,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$s',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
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
                                        fontSize: 9.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // 7-day grid
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final colW = constraints.maxWidth / 7;
                            return Stack(
                              children: [
                                // Subtle grid lines
                                for (var r = 0; r < 10; r++)
                                  Positioned(
                                    top: r * _rowHeight,
                                    left: 0,
                                    right: 0,
                                    child: Divider(
                                      height: 1,
                                      color: scheme.outlineVariant.withValues(
                                        alpha: 0.28,
                                      ),
                                    ),
                                  ),
                                for (final course in weekCourses)
                                  Positioned(
                                    left: (course.dayOfWeek - 1) * colW + 2,
                                    top: (course.startSection - 1) * _rowHeight + 2,
                                    width: colW - 4,
                                    height: course.span * _rowHeight - 4,
                                    child: GestureDetector(
                                      onTap: () => _showCourseSheet(
                                        context,
                                        controller,
                                        course,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: ZutAppTheme.courseFill(
                                            course.colorIndex,
                                            brightness,
                                          ),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: ZutAppTheme.courseBar(
                                              course.colorIndex,
                                            ).withValues(alpha: 0.45),
                                            width: 1,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              course.name,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                height: 1.2,
                                                decoration: course.cancelled
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                            ),
                                            if (course.room.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                '@${course.room}',
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  color: scheme.onSurfaceVariant,
                                                  height: 1.15,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_course_fab',
        onPressed: () => _openCourseEditor(context, controller),
        icon: const Icon(Icons.add_rounded),
        label: const Text('加课'),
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
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '选择周次（当前为第 $actualWeek 周）',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var w = 1; w <= 20; w++)
                    ChoiceChip(
                      label: Text('第$w周'),
                      selected: w == currentSelected,
                      onSelected: (_) {
                        setState(() => _selectedWeek = w);
                        Navigator.pop(ctx);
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
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                course.name,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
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
  }) async {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final roomCtrl = TextEditingController(text: editing?.room ?? '');
    final teacherCtrl = TextEditingController(text: editing?.teacher ?? '');
    final weeksCtrl = TextEditingController(
      text: editing == null ? '1-16周' : editing.weeksLabel,
    );
    final noteCtrl = TextEditingController(text: editing?.note ?? '');
    var day = editing?.dayOfWeek ?? 1;
    var start = editing?.startSection ?? 1;
    var end = editing?.endSection ?? 2;
    var colorIndex = editing?.colorIndex ?? (controller.courses.length % 8);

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
                    labelText: '周次（如 1-16周 / 1-15单周 / 1-8,10-16周）',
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
                  children: [
                    for (var i = 0; i < 8; i++)
                      GestureDetector(
                        onTap: () => setLocal(() => colorIndex = i),
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: ZutAppTheme.courseBar(i),
                          child: colorIndex == i
                              ? const Icon(
                                  Icons.check,
                                  size: 15,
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
              '支持两种格式：\n1) 中工金智教务 xskcb.do 返回的 JSON\n2) WakeUp 课程表 CSV（课程名称,星期,开始节,结束节,老师,地点,周数）',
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('导入失败：$e')),
                  );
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
          content: Text('已生成 RFC 5545 标准 .ics 日历内容并复制到剪贴板，保存为 .ics 文件即可导入系统日历'),
        ),
      );
    }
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isToday ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            weekdayShortNames[dayOfWeek - 1],
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: isToday ? scheme.primary : null,
            ),
          ),
          Text(
            '${date.month}/${date.day}',
            style: TextStyle(
              fontSize: 10,
              color: isToday ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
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
