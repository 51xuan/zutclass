import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/course.dart';
import '../../core/models/zut_calendar.dart';
import '../../core/state/app_controller.dart';
import '../../data/zut_campus_data.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final q = _query.trim().toLowerCase();

    final matchedCourses = q.isEmpty
        ? const <Course>[]
        : controller.courses
              .where(
                (c) =>
                    c.name.toLowerCase().contains(q) ||
                    c.teacher.toLowerCase().contains(q) ||
                    c.room.toLowerCase().contains(q),
              )
              .toList();

    final matchedGrades = q.isEmpty
        ? const []
        : controller.grades
              .where(
                (g) =>
                    g.courseName.toLowerCase().contains(q) ||
                    g.term.toLowerCase().contains(q),
              )
              .toList();

    final matchedExams = q.isEmpty
        ? const []
        : controller.exams
              .where(
                (e) =>
                    e.courseName.toLowerCase().contains(q) ||
                    e.room.toLowerCase().contains(q),
              )
              .toList();

    final matchedTasks = q.isEmpty
        ? const []
        : controller.tasks
              .where(
                (t) =>
                    t.title.toLowerCase().contains(q) ||
                    t.courseName.toLowerCase().contains(q) ||
                    t.note.toLowerCase().contains(q),
              )
              .toList();

    final matchedPickups = q.isEmpty
        ? const []
        : controller.pickups
              .where(
                (p) =>
                    p.code.toLowerCase().contains(q) ||
                    p.station.toLowerCase().contains(q) ||
                    p.courier.toLowerCase().contains(q),
              )
              .toList();

    final matchedPlaces = q.isEmpty
        ? const <ZutLandmark>[]
        : ZutCampusDirectory.landmarks.where((l) => l.matches(q)).toList();

    final matchedEvents = q.isEmpty
        ? const <ZutCalendarEvent>[]
        : [
            ...ZutAcademicCalendar.officialEvents,
            ...controller.customEvents,
          ].where((e) => e.title.toLowerCase().contains(q)).toList();

    final totalHits =
        matchedCourses.length +
        matchedGrades.length +
        matchedExams.length +
        matchedTasks.length +
        matchedPickups.length +
        matchedPlaces.length +
        matchedEvents.length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '搜索课程、老师、教室、成绩、考场、快递、建筑...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            filled: false,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_rounded),
              onPressed: () {
                _ctrl.clear();
                setState(() => _query = '');
              },
            ),
        ],
      ),
      body: q.isEmpty
          ? const Center(
              child: Text(
                '输入关键词，一键检索课表、成绩、考试、待办、快递与中工建筑',
                style: TextStyle(fontSize: 13),
              ),
            )
          : totalHits == 0
          ? const Center(child: Text('没有找到相关内容'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (matchedCourses.isNotEmpty) ...[
                  _GroupHeader('课程 (${matchedCourses.length})'),
                  for (final c in matchedCourses)
                    ListTile(
                      leading: const Icon(Icons.menu_book_outlined),
                      title: Text(c.name),
                      subtitle: Text(
                        '${weekdayFullNames[c.dayOfWeek - 1]} ${c.startSection}-${c.endSection}节 · ${c.room} · ${c.teacher} · ${c.weeksLabel}',
                      ),
                    ),
                ],
                if (matchedExams.isNotEmpty) ...[
                  _GroupHeader('考试安排 (${matchedExams.length})'),
                  for (final e in matchedExams)
                    ListTile(
                      leading: const Icon(Icons.assignment_outlined),
                      title: Text(e.courseName),
                      subtitle: Text(
                        '${e.timeText} · ${e.room}${e.seatNo.isEmpty ? "" : " · ${e.seatNo}座"}',
                      ),
                    ),
                ],
                if (matchedGrades.isNotEmpty) ...[
                  _GroupHeader('成绩 (${matchedGrades.length})'),
                  for (final g in matchedGrades)
                    ListTile(
                      leading: const Icon(Icons.workspace_premium_outlined),
                      title: Text(g.courseName),
                      subtitle: Text(
                        '${g.term} · ${g.credit}学分 · 绩点 ${g.gpa.toStringAsFixed(2)}',
                      ),
                      trailing: Text(
                        g.scoreText,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                ],
                if (matchedTasks.isNotEmpty) ...[
                  _GroupHeader('待办 (${matchedTasks.length})'),
                  for (final t in matchedTasks)
                    ListTile(
                      leading: Icon(
                        t.completed
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                      ),
                      title: Text(t.title),
                      subtitle: Text(t.courseName),
                    ),
                ],
                if (matchedPickups.isNotEmpty) ...[
                  _GroupHeader('快递取件码 (${matchedPickups.length})'),
                  for (final p in matchedPickups)
                    ListTile(
                      leading: const Icon(Icons.local_shipping_outlined),
                      title: Text(p.code),
                      subtitle: Text(p.station),
                    ),
                ],
                if (matchedPlaces.isNotEmpty) ...[
                  _GroupHeader('校园建筑 (${matchedPlaces.length})'),
                  for (final l in matchedPlaces)
                    ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text('${l.name} (${l.campus.label})'),
                      subtitle: Text(l.description),
                    ),
                ],
                if (matchedEvents.isNotEmpty) ...[
                  _GroupHeader('校历日程 (${matchedEvents.length})'),
                  for (final ev in matchedEvents)
                    ListTile(
                      leading: const Icon(Icons.event_outlined),
                      title: Text(ev.title),
                      subtitle: Text(ev.statusText(DateTime.now())),
                    ),
                ],
              ],
            ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
