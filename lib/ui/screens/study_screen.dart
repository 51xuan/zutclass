import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/friend_schedule.dart';
import '../../core/models/task_model.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  int _segment = 0; // 0: tasks, 1: calendar, 2: friends
  bool _onlyExams = false;
  int? _friendWeek;
  final Set<String> _selectedFriendIds = {};

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '学习与校历',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_segment == 0)
            IconButton(
              tooltip: '添加待办或考试',
              icon: const Icon(Icons.add_task_rounded),
              onPressed: () => _openTaskDialog(context, controller),
            )
          else if (_segment == 1)
            IconButton(
              tooltip: '添加自定义倒计时',
              icon: const Icon(Icons.event_available_rounded),
              onPressed: () => _openEventDialog(context, controller),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('待办 / 考试')),
                ButtonSegment(value: 1, label: Text('中工校历')),
                ButtonSegment(value: 2, label: Text('好友空课')),
              ],
              selected: {_segment},
              onSelectionChanged: (s) => setState(() => _segment = s.first),
            ),
          ),
          Expanded(
            child: switch (_segment) {
              0 => _buildTasksTab(context, controller),
              1 => _buildCalendarTab(context, controller),
              _ => _buildFriendsTab(context, controller),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTasksTab(BuildContext context, AppController controller) {
    final now = DateTime.now();
    final tasks = controller.tasks
        .where((t) => !_onlyExams || t.isExam)
        .toList()
      ..sort((a, b) {
        if (a.completed != b.completed) return a.completed ? 1 : -1;
        final ad = a.dueAt ?? DateTime(2099);
        final bd = b.dueAt ?? DateTime(2099);
        return ad.compareTo(bd);
      });

    final examCount = controller.tasks
        .where((t) => t.isExam && !t.completed)
        .length;
    final pendingCount = controller.tasks.where((t) => !t.completed).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 114),
      children: [
        Row(
          children: [
            FilterChip(
              label: Text('全部待办 ($pendingCount)'),
              selected: !_onlyExams,
              onSelected: (_) => setState(() => _onlyExams = false),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: Text('仅看考试 ($examCount)'),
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
        const SizedBox(height: 12),
        if (tasks.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('暂无待办，点右上角记录作业或考试倒计时吧~')),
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
                            color: task.isExam
                                ? Theme.of(context).colorScheme.error
                                : Theme.of(context).colorScheme.primary,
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
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  String _dueBadge(int days) {
    if (days < 0) return '已过期 ${-days} 天';
    if (days == 0) return '今天截止';
    return '还剩 $days 天';
  }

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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeTerm.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '官方校历起止：${DateFormat('yyyy-MM-dd').format(activeTerm.startDate)} 至 ${DateFormat('yyyy-MM-dd').format(activeTerm.endDate)}（共 ${activeTerm.totalWeeks} 教学周）',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '数据来源：中原工学院教务处 jwc.zut.edu.cn/fwxx/xl.htm',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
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
        Card(
          child: Padding(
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
          decoration: const InputDecoration(
            hintText: '粘贴好友发来的 ZUT1:... 口令',
          ),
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('口令无效：$e')),
                  );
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
                  title: Text('截止 / 考试日期：${DateFormat('yyyy-MM-dd').format(dueDate)}'),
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
