import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/exam_model.dart';
import '../../core/models/friend_schedule.dart';
import '../../core/models/grade_model.dart';
import '../../core/models/task_model.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';
import '../../data/zut_jw_webview.dart';
import '../widgets/glass_card.dart';
import 'semester_stats_screen.dart';

class StudyScreen extends StatefulWidget {
  const StudyScreen({
    super.key,
    this.initialSubTab = 0,
    this.onSubTabChanged,
  });

  final int initialSubTab;
  final ValueChanged<int>? onSubTabChanged;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  late int _segment = widget.initialSubTab; // 0: grades/GPA, 1: exams & tasks, 2: calendar, 3: friends
  bool _onlyExams = false;
  int? _friendWeek;
  final Set<String> _selectedFriendIds = {};
  double _simCredits = 18.0;
  double _simGpa = 3.8;
  String? _selectedGradeTerm; // null = 全部学期

  @override
  void didUpdateWidget(covariant StudyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubTab != oldWidget.initialSubTab) {
      _segment = widget.initialSubTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '学业与考试',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '学期统计 / 调休 / 存档',
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () {
              Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const SemesterToolsScreen()),
              );
            },
          ),
          if (_segment == 1)
            IconButton(
              tooltip: '添加待办或考试',
              icon: const Icon(Icons.add_task_rounded),
              onPressed: () => _openTaskDialog(context, controller),
            )
          else if (_segment == 2)
            IconButton(
              tooltip: '添加自定义倒计时',
              icon: const Icon(Icons.event_available_rounded),
              onPressed: () => _openEventDialog(context, controller),
            ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                for (final item in const [
                  (0, '成绩 / GPA'),
                  (1, '考试 / 待办'),
                  (2, '中工校历'),
                  (3, '好友空课'),
                ]) ...[
                  ChoiceChip(
                    label: Text(item.$2),
                    selected: _segment == item.$1,
                    onSelected: (_) {
                      setState(() => _segment = item.$1);
                      widget.onSubTabChanged?.call(item.$1);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: switch (_segment) {
              0 => _buildGradesTab(context, controller),
              1 => _buildExamsAndTasksTab(context, controller),
              2 => _buildCalendarTab(context, controller),
              _ => _buildFriendsTab(context, controller),
            },
          ),
        ],
      ),
    );
  }

  // ==================== 0. GRADES & GPA ====================

  Widget _buildGradesTab(BuildContext context, AppController controller) {
    final grades = controller.grades;
    final allSummary = GpaSummary.compute(grades);
    final availableTerms = allSummary.byTerm.map((e) => e.term).toList().reversed.toList();
    final activeTerm = (_selectedGradeTerm != null && availableTerms.contains(_selectedGradeTerm))
        ? _selectedGradeTerm
        : null;
    final visibleGrades = activeTerm == null
        ? grades
        : grades.where((g) => (g.term.isEmpty ? '其他学期' : g.term) == activeTerm).toList();
    final summary = GpaSummary.compute(visibleGrades);
    final projected = allSummary.simulate(
      addedCredits: _simCredits,
      targetGpa: _simGpa,
    );
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeTerm == null ? '加权平均绩点 (GPA)' : '$activeTerm 绩点 (GPA)',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        visibleGrades.isEmpty
                            ? '--'
                            : summary.weightedGpa.toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: scheme.primary,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '加权均分 ${visibleGrades.isEmpty ? "--" : summary.weightedScore.toStringAsFixed(1)}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '已修 ${summary.totalCredits.toStringAsFixed(1)} 学分 · ${visibleGrades.length} 门',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _importGradesFromJw(context, controller),
                      icon: const Icon(Icons.school_outlined, size: 18),
                      label: const Text('融合门户查成绩'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () => _openManualGradeDialog(context, controller),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('手录'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (allSummary.byTerm.isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
            enableBlur: controller.glassEffect,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '各学期 GPA 走势',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final point in allSummary.byTerm)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                point.gpa.toStringAsFixed(2),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: 24,
                                height: math.max(
                                  10,
                                  74 * (point.gpa / 5.0).clamp(0.0, 1.0),
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                point.term.length > 7
                                    ? point.term.substring(2)
                                    : point.term,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 9.5),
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
        ],
        const SizedBox(height: 12),
        // GPA What-if simulator
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'GPA 模拟算分器',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Text(
                    '预测总 GPA：${projected.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text('下学期学分 ${_simCredits.round()}'),
                  Expanded(
                    child: Slider(
                      value: _simCredits,
                      min: 4,
                      max: 35,
                      onChanged: (v) => setState(() => _simCredits = v),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text('目标绩点 ${_simGpa.toStringAsFixed(1)}'),
                  Expanded(
                    child: Slider(
                      value: _simGpa,
                      min: 1.0,
                      max: 5.0,
                      onChanged: (v) => setState(() => _simGpa = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (availableTerms.length > 1) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('全部学期 (${grades.length})'),
                  selected: activeTerm == null,
                  onSelected: (_) => setState(() => _selectedGradeTerm = null),
                ),
                const SizedBox(width: 8),
                for (final term in availableTerms) ...[
                  ChoiceChip(
                    label: Text(term),
                    selected: activeTerm == term,
                    onSelected: (_) => setState(() => _selectedGradeTerm = term),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (visibleGrades.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(
                child: Text('点击上方「融合门户查成绩」，登录后打开「成绩查询」即可一键导入全部历年成绩并自动算绩点'),
              ),
            ),
          )
        else
          for (final g in visibleGrades) ...[
            Card(
              child: ListTile(
                title: Text(
                  g.courseName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    if (g.term.isNotEmpty) g.term,
                    '${g.credit} 学分',
                    '绩点 ${g.gpa.toStringAsFixed(2)}',
                    if (g.courseType.isNotEmpty) g.courseType,
                  ].join(' · '),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      g.scoreText,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: g.passed ? scheme.primary : scheme.error,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () => controller.deleteGrade(g.id),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Future<void> _importGradesFromJw(
    BuildContext context,
    AppController controller,
  ) async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => const ZutJwWebViewScreen(mode: ZutPortalMode.grades),
      ),
    );
    List<GradeRecord>? imported;
    var merge = false;
    if (result is GradeExtractResult) {
      imported = result.grades;
      merge = result.merge;
    } else if (result is List<GradeRecord>) {
      imported = result;
    }
    if (imported != null && imported.isNotEmpty) {
      if (merge) {
        await controller.mergeGrades(imported);
      } else {
        await controller.replaceGrades(imported);
      }
      final terms = GpaSummary.compute(controller.grades).byTerm.length;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              merge
                  ? '已合并导入 ${imported.length} 门成绩（当前共 ${controller.grades.length} 门 · $terms 个学期）'
                  : '已成功导入 ${imported.length} 门成绩（覆盖 $terms 个学期）！',
            ),
          ),
        );
      }
    }
  }

  Future<void> _openManualGradeDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final nameCtrl = TextEditingController();
    final termCtrl = TextEditingController(text: '2026-2027-1');
    final creditCtrl = TextEditingController(text: '3.0');
    final scoreCtrl = TextEditingController(text: '88');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('手动记录成绩'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: '课程名称 *'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: termCtrl,
              decoration: const InputDecoration(labelText: '学期'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: creditCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: '学分'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: scoreCtrl,
                    decoration: const InputDecoration(labelText: '成绩 (如88/优)'),
                  ),
                ),
              ],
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
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final scoreText = scoreCtrl.text.trim();
              final scoreNum = GradeParser.parseScoreNum(scoreText);
              await controller.upsertGrade(
                GradeRecord(
                  id: 'gm_${DateTime.now().millisecondsSinceEpoch}',
                  courseName: name,
                  term: termCtrl.text.trim(),
                  credit: double.tryParse(creditCtrl.text.trim()) ?? 2.0,
                  scoreText: scoreText,
                  scoreNum: scoreNum,
                  gpa: GradeParser.scoreToGpa(scoreText, scoreNum),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  // ==================== 1. EXAMS & TASKS ====================

  Widget _buildExamsAndTasksTab(
    BuildContext context,
    AppController controller,
  ) {
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    final tasks = controller.tasks
        .where((t) => !_onlyExams || t.isExam)
        .toList()
      ..sort((a, b) {
        if (a.completed != b.completed) return a.completed ? 1 : -1;
        return (a.dueAt ?? DateTime(2099)).compareTo(b.dueAt ?? DateTime(2099));
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        // Official ZUT Exam Schedule Card
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.assignment_outlined, color: scheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    '中工官方考试安排 (${controller.exams.length})',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => _importExamsFromJw(context, controller),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('教务导入'),
                  ),
                ],
              ),
              if (controller.exams.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '点击右上角「教务导入」，在融合门户打开「我的考试安排」即可一键同步考场教室与座位号。',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ] else ...[
                const SizedBox(height: 10),
                for (final exam in controller.exams)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      exam.courseName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${exam.timeText}\n${exam.room}${exam.seatNo.isEmpty ? "" : " · 第 ${exam.seatNo} 座"}',
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (exam.daysUntil(now) != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.errorContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _dueBadge(exam.daysUntil(now)!),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: scheme.error,
                              ),
                            ),
                          ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => controller.deleteExam(exam.id),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            FilterChip(
              label: Text(
                '全部待办 (${controller.tasks.where((t) => !t.completed).length})',
              ),
              selected: !_onlyExams,
              onSelected: (_) => setState(() => _onlyExams = false),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('仅看考试'),
              selected: _onlyExams,
              onSelected: (_) => setState(() => _onlyExams = true),
            ),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: () => _openTaskDialog(context, controller),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('新建'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (tasks.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(child: Text('暂无待办，点上方记录作业或考试倒计时吧~')),
            ),
          )
        else
          for (final task in tasks) ...[
            Card(
              child: ListTile(
                leading: Checkbox(
                  value: task.completed,
                  onChanged: (_) => controller.toggleTask(task.id),
                ),
                title: Text(
                  task.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration: task.completed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (task.courseName.isNotEmpty || task.note.isNotEmpty)
                      Text(
                        [
                          if (task.courseName.isNotEmpty) task.courseName,
                          if (task.note.isNotEmpty) task.note,
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (task.dueAt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${DateFormat('M月d日').format(task.dueAt!)} · ${_dueBadge(task.daysRemaining(now)!)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: task.isExam ? scheme.error : scheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  onPressed: () => controller.deleteTask(task.id),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Future<void> _importExamsFromJw(
    BuildContext context,
    AppController controller,
  ) async {
    final imported = await Navigator.push<List<ExamItem>>(
      context,
      MaterialPageRoute(
        builder: (_) => const ZutJwWebViewScreen(mode: ZutPortalMode.exams),
      ),
    );
    if (imported != null && imported.isNotEmpty) {
      await controller.replaceExams(imported);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已导入 ${imported.length} 场官方考试安排！')),
        );
      }
    }
  }

  String _dueBadge(int days) {
    if (days < 0) return '已过 ${-days} 天';
    if (days == 0) return '就是今天';
    return '剩 $days 天';
  }

  // ==================== 2. CALENDAR ====================

  Widget _buildCalendarTab(BuildContext context, AppController controller) {
    final now = DateTime.now();
    final activeTerm = ZutAcademicCalendar.activeTermFor(now);
    final allEvents = [
      ...ZutAcademicCalendar.officialEvents,
      ...controller.customEvents,
    ]..sort((a, b) => a.date.compareTo(b.date));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      activeTerm.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const SemesterToolsScreen(initialTab: 1),
                        ),
                      );
                    },
                    icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                    label: const Text('调休管理'),
                  ),
                ],
              ),
              Text(
                '官方校历起止：${DateFormat('yyyy-MM-dd').format(activeTerm.startDate)} 至 ${DateFormat('yyyy-MM-dd').format(activeTerm.endDate)}（共 ${activeTerm.totalWeeks} 教学周）',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final event in allEvents) ...[
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _eventColor(
                  context,
                  event.kind,
                ).withValues(alpha: 0.16),
                child: Icon(
                  _eventIcon(event.kind),
                  size: 20,
                  color: _eventColor(context, event.kind),
                ),
              ),
              title: Text(
                event.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  DateFormat('yyyy年M月d日').format(event.date),
                  if (event.endDate != null)
                    '至 ${DateFormat('M月d日').format(event.endDate!)}',
                  if (event.note.isNotEmpty) '· ${event.note}',
                ].join(' '),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      event.statusText(now),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  if (event.kind == CalendarEventKind.custom)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => controller.deleteCustomEvent(event.id),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  // ==================== 3. FRIENDS ====================

  Widget _buildFriendsTab(BuildContext context, AppController controller) {
    final week = _friendWeek ?? controller.currentWeek;
    final selectedFriends = controller.friends
        .where((f) => _selectedFriendIds.contains(f.id))
        .toList();

    final schedulesToCompare = <List<Course>>[
      controller.courses,
      for (final f in selectedFriends) f.courses,
    ];
    final commonFree = FriendShareCodec.findCommonFreeSlots(
      allSchedules: schedulesToCompare,
      week: week,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        GlassCard(
          enableBlur: controller.glassEffect,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '离线课表交换 · 找共同空课',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                '全程本地计算，无需服务器。分享前可隐藏课程名与教室，仅暴露有课时间段。',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          _openShareMyCodeDialog(context, controller),
                      icon: const Icon(Icons.ios_share_rounded, size: 18),
                      label: const Text('生成我的口令'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openImportFriendDialog(context, controller),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('导入好友口令'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (controller.friends.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        '选择比对好友',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      DropdownButton<int>(
                        value: week,
                        underline: const SizedBox.shrink(),
                        items: [
                          for (var w = 1; w <= 19; w++)
                            DropdownMenuItem(value: w, child: Text('第$w周')),
                        ],
                        onChanged: (v) => setState(() => _friendWeek = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in controller.friends)
                        InputChip(
                          label: Text(f.nickname),
                          selected: _selectedFriendIds.contains(f.id),
                          onSelected: (checked) {
                            setState(() {
                              if (checked) {
                                _selectedFriendIds.add(f.id);
                              } else {
                                _selectedFriendIds.remove(f.id);
                              }
                            });
                          },
                          onDeleted: () {
                            _selectedFriendIds.remove(f.id);
                            controller.deleteFriend(f.id);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedFriends.isEmpty
                      ? '第 $week 周 我的空课大节（共 ${commonFree.length} 个）'
                      : '第 $week 周 我 + ${selectedFriends.map((e) => e.nickname).join("、")} 共同空课（${commonFree.length} 个）',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                if (commonFree.isEmpty)
                  const Text('这一周没有完全重合的空课大节，换一周看看吧~')
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final slot in commonFree)
                        Chip(
                          label: Text(
                            slot.label,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openShareMyCodeDialog(
    BuildContext context,
    AppController controller,
  ) async {
    var hideName = false;
    var hideRoom = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final code = FriendShareCodec.encode(
            nickname: controller.userNickname,
            courses: controller.courses,
            hideCourseName: hideName,
            hideRoom: hideRoom,
          );
          return AlertDialog(
            title: const Text('我的课表分享口令'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('隐藏课程名称（仅显示“有课”）'),
                  value: hideName,
                  onChanged: (v) => setLocal(() => hideName = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('隐藏上课教室'),
                  value: hideRoom,
                  onChanged: (v) => setLocal(() => hideRoom = v),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    code,
                    maxLines: 4,
                    style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('关闭'),
              ),
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('分享口令已复制，发给中工好友粘贴即可比对空课')),
                    );
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('复制口令'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openImportFriendDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('导入好友课表口令'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: const InputDecoration(hintText: '粘贴好友发来的 ZUT1:... 口令'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final friend = FriendShareCodec.decode(ctrl.text);
                await controller.addFriendSchedule(friend);
                setState(() => _selectedFriendIds.add(friend.id));
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('口令无效：$e')));
                }
              }
            },
            child: const Text('导入'),
          ),
        ],
      ),
    );
  }

  Future<void> _openTaskDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final titleCtrl = TextEditingController();
    final courseCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var isExam = false;
    var dueDate = DateTime.now().add(const Duration(days: 3));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('新建待办 / 考试倒计时'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: '标题 *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: courseCtrl,
                  decoration: const InputDecoration(labelText: '所属课程或标签'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: '备注 / 考场地点'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('标记为考试倒计时'),
                  value: isExam,
                  onChanged: (v) => setLocal(() => isExam = v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '截止 / 考试日期：${DateFormat('yyyy-MM-dd').format(dueDate)}',
                  ),
                  trailing: const Icon(Icons.calendar_month_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: dueDate,
                      firstDate: DateTime(2025),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setLocal(() => dueDate = picked);
                  },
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
                if (titleCtrl.text.trim().isEmpty) return;
                await controller.upsertTask(
                  StudyTask(
                    id: 't_${DateTime.now().millisecondsSinceEpoch}',
                    title: titleCtrl.text.trim(),
                    courseName: courseCtrl.text.trim(),
                    note: noteCtrl.text.trim(),
                    dueAt: dueDate,
                    isExam: isExam,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEventDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final titleCtrl = TextEditingController();
    var target = DateTime.now().add(const Duration(days: 14));
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('添加校历倒计时'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: '日程名称（如 考研初试 / 毕业答辩）',
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('日期：${DateFormat('yyyy-MM-dd').format(target)}'),
                trailing: const Icon(Icons.calendar_today_rounded),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: target,
                    firstDate: DateTime(2025),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) setLocal(() => target = picked);
                },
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
                if (titleCtrl.text.trim().isEmpty) return;
                await controller.addCustomEvent(
                  ZutCalendarEvent(
                    id: 'ev_${DateTime.now().millisecondsSinceEpoch}',
                    title: titleCtrl.text.trim(),
                    date: target,
                    kind: CalendarEventKind.custom,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _eventIcon(CalendarEventKind kind) => switch (kind) {
    CalendarEventKind.holiday => Icons.celebration_rounded,
    CalendarEventKind.vacation => Icons.beach_access_rounded,
    CalendarEventKind.opening => Icons.school_rounded,
    CalendarEventKind.sports => Icons.directions_run_rounded,
    CalendarEventKind.custom => Icons.star_rounded,
  };

  Color _eventColor(BuildContext context, CalendarEventKind kind) =>
      switch (kind) {
        CalendarEventKind.holiday => Colors.redAccent,
        CalendarEventKind.vacation => Colors.teal,
        CalendarEventKind.opening => Theme.of(context).colorScheme.primary,
        CalendarEventKind.sports => Colors.orange,
        CalendarEventKind.custom => Colors.indigo,
      };
}
