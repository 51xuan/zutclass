enum TaskPriority { normal, important, urgent }

class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    this.courseName = '',
    this.dueAt,
    this.isExam = false,
    this.priority = TaskPriority.normal,
    this.completed = false,
    this.repeatWeekly = false,
    this.note = '',
    this.subtasks = const [],
  });

  final String id;
  final String title;
  final String courseName;
  final DateTime? dueAt;
  final bool isExam;
  final TaskPriority priority;
  final bool completed;
  final bool repeatWeekly;
  final String note;
  final List<SubTaskItem> subtasks;

  int? daysRemaining(DateTime now) {
    final due = dueAt;
    if (due == null) return null;
    final from = DateTime.utc(now.year, now.month, now.day);
    final to = DateTime.utc(due.year, due.month, due.day);
    return to.difference(from).inDays;
  }

  StudyTask copyWith({
    String? title,
    String? courseName,
    DateTime? dueAt,
    bool clearDue = false,
    bool? isExam,
    TaskPriority? priority,
    bool? completed,
    bool? repeatWeekly,
    String? note,
    List<SubTaskItem>? subtasks,
  }) {
    return StudyTask(
      id: id,
      title: title ?? this.title,
      courseName: courseName ?? this.courseName,
      dueAt: clearDue ? null : (dueAt ?? this.dueAt),
      isExam: isExam ?? this.isExam,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      repeatWeekly: repeatWeekly ?? this.repeatWeekly,
      note: note ?? this.note,
      subtasks: subtasks ?? this.subtasks,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'courseName': courseName,
    'dueAt': dueAt?.toIso8601String(),
    'isExam': isExam,
    'priority': priority.name,
    'completed': completed,
    'repeatWeekly': repeatWeekly,
    'note': note,
    'subtasks': subtasks.map((e) => e.toJson()).toList(),
  };

  factory StudyTask.fromJson(Map<String, dynamic> json) {
    final rawSub = json['subtasks'];
    return StudyTask(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      courseName: '${json['courseName'] ?? ''}',
      dueAt: json['dueAt'] != null ? DateTime.tryParse('${json['dueAt']}') : null,
      isExam: json['isExam'] == true,
      priority: TaskPriority.values.firstWhere(
        (p) => p.name == json['priority'],
        orElse: () => TaskPriority.normal,
      ),
      completed: json['completed'] == true,
      repeatWeekly: json['repeatWeekly'] == true,
      note: '${json['note'] ?? ''}',
      subtasks: rawSub is List
          ? rawSub
                .whereType<Map>()
                .map((e) => SubTaskItem.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
    );
  }
}

class SubTaskItem {
  const SubTaskItem({required this.title, this.done = false});

  final String title;
  final bool done;

  SubTaskItem copyWith({String? title, bool? done}) =>
      SubTaskItem(title: title ?? this.title, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'title': title, 'done': done};

  factory SubTaskItem.fromJson(Map<String, dynamic> json) => SubTaskItem(
    title: '${json['title'] ?? ''}',
    done: json['done'] == true,
  );
}
