enum CalendarEventKind { holiday, vacation, opening, sports, custom }

class ZutCalendarTerm {
  const ZutCalendarTerm({
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.totalWeeks,
  });

  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final int totalWeeks;

  bool contains(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return !d.isBefore(startDate) && !d.isAfter(endDate);
  }
}

class ZutCalendarEvent {
  const ZutCalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    this.endDate,
    required this.kind,
    this.note = '',
  });

  final String id;
  final String title;
  final DateTime date;
  final DateTime? endDate;
  final CalendarEventKind kind;
  final String note;

  DateTime get effectiveEnd => endDate ?? date;

  int daysUntil(DateTime now) {
    final from = DateTime.utc(now.year, now.month, now.day);
    final to = DateTime.utc(date.year, date.month, date.day);
    return to.difference(from).inDays;
  }

  int get durationDays {
    final a = DateTime.utc(date.year, date.month, date.day);
    final b = DateTime.utc(
      effectiveEnd.year,
      effectiveEnd.month,
      effectiveEnd.day,
    );
    return b.difference(a).inDays + 1;
  }

  String statusText(DateTime now) {
    final until = daysUntil(now);
    if (until > 0) return '还有 $until 天';
    final endUntil = DateTime.utc(
      effectiveEnd.year,
      effectiveEnd.month,
      effectiveEnd.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    if (endUntil < 0) return '已结束';
    if (durationDays == 1) return '就是今天';
    return '进行中 · 第 ${1 - until}/$durationDays 天';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date.toIso8601String(),
    'endDate': endDate?.toIso8601String(),
    'kind': kind.name,
    'note': note,
  };

  factory ZutCalendarEvent.fromJson(Map<String, dynamic> json) =>
      ZutCalendarEvent(
        id: '${json['id'] ?? ''}',
        title: '${json['title'] ?? ''}',
        date: DateTime.parse('${json['date']}'),
        endDate: json['endDate'] != null
            ? DateTime.parse('${json['endDate']}')
            : null,
        kind: CalendarEventKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => CalendarEventKind.custom,
        ),
        note: '${json['note'] ?? ''}',
      );
}

/// Official 2026-2027 Zhongyuan University of Technology academic calendar
/// verified from https://jwc.zut.edu.cn/fwxx/xl.htm.
class ZutAcademicCalendar {
  const ZutAcademicCalendar._();

  static const sourceUrl = 'https://jwc.zut.edu.cn/fwxx/xl.htm';

  static final List<ZutCalendarTerm> terms2026to2027 = [
    ZutCalendarTerm(
      name: '2026-2027 学年第一学期（秋）',
      startDate: DateTime(2026, 9, 7),
      endDate: DateTime(2027, 1, 17),
      totalWeeks: 19,
    ),
    ZutCalendarTerm(
      name: '2026-2027 学年第二学期（春）',
      startDate: DateTime(2027, 2, 22),
      endDate: DateTime(2027, 7, 4),
      totalWeeks: 19,
    ),
  ];

  static final List<ZutCalendarEvent> officialEvents = [
    ZutCalendarEvent(
      id: 'zut-2026-reg',
      title: '老生报到注册',
      date: DateTime(2026, 9, 4),
      endDate: DateTime(2026, 9, 5),
      kind: CalendarEventKind.opening,
      note: '2026秋季学期本科/研究生老生报到',
    ),
    ZutCalendarEvent(
      id: 'zut-2026-open',
      title: '秋季学期正式上课',
      date: DateTime(2026, 9, 7),
      kind: CalendarEventKind.opening,
      note: '共19教学周；本科新生9月7日-20日军训',
    ),
    ZutCalendarEvent(
      id: 'zut-2026-midautumn',
      title: '中秋节',
      date: DateTime(2026, 9, 25),
      kind: CalendarEventKind.holiday,
    ),
    ZutCalendarEvent(
      id: 'zut-2026-national',
      title: '国庆节',
      date: DateTime(2026, 10, 1),
      endDate: DateTime(2026, 10, 7),
      kind: CalendarEventKind.holiday,
      note: '调休安排以学校官方通知为准',
    ),
    ZutCalendarEvent(
      id: 'zut-2027-newyear',
      title: '元旦',
      date: DateTime(2027, 1, 1),
      kind: CalendarEventKind.holiday,
    ),
    ZutCalendarEvent(
      id: 'zut-2027-winter',
      title: '学生放寒假',
      date: DateTime(2027, 1, 18),
      endDate: DateTime(2027, 2, 20),
      kind: CalendarEventKind.vacation,
      note: '教职工1月21日放假',
    ),
    ZutCalendarEvent(
      id: 'zut-2027-spring-reg',
      title: '春季学期报到注册',
      date: DateTime(2027, 2, 21),
      kind: CalendarEventKind.opening,
    ),
    ZutCalendarEvent(
      id: 'zut-2027-spring-open',
      title: '春季学期正式上课',
      date: DateTime(2027, 2, 22),
      kind: CalendarEventKind.opening,
      note: '共19教学周',
    ),
    ZutCalendarEvent(
      id: 'zut-2027-qingming',
      title: '清明节',
      date: DateTime(2027, 4, 5),
      kind: CalendarEventKind.holiday,
    ),
    ZutCalendarEvent(
      id: 'zut-2027-sports',
      title: '中原工学院校运动会',
      date: DateTime(2027, 4, 22),
      endDate: DateTime(2027, 4, 23),
      kind: CalendarEventKind.sports,
    ),
    ZutCalendarEvent(
      id: 'zut-2027-labor',
      title: '劳动节',
      date: DateTime(2027, 5, 1),
      kind: CalendarEventKind.holiday,
    ),
    ZutCalendarEvent(
      id: 'zut-2027-dragonboat',
      title: '端午节',
      date: DateTime(2027, 6, 9),
      kind: CalendarEventKind.holiday,
    ),
    ZutCalendarEvent(
      id: 'zut-2027-summer',
      title: '学生放暑假',
      date: DateTime(2027, 7, 5),
      endDate: DateTime(2027, 8, 31),
      kind: CalendarEventKind.vacation,
      note: '教职工7月8日放假',
    ),
  ];

  static ZutCalendarTerm activeTermFor(DateTime now) {
    for (final term in terms2026to2027) {
      if (term.contains(now)) return term;
    }
    if (now.isBefore(terms2026to2027.first.startDate)) {
      return terms2026to2027.first;
    }
    if (now.isAfter(terms2026to2027.first.endDate) &&
        now.isBefore(terms2026to2027.last.endDate)) {
      return terms2026to2027.last;
    }
    return terms2026to2027.first;
  }

  static int weekNumberFor(DateTime semesterStart, DateTime target) {
    final startUtc = DateTime.utc(
      semesterStart.year,
      semesterStart.month,
      semesterStart.day,
    );
    final targetUtc = DateTime.utc(target.year, target.month, target.day);
    final diff = targetUtc.difference(startUtc).inDays;
    if (diff < 0) return 1;
    return (diff ~/ 7) + 1;
  }

  static DateTime dateForWeekDay(
    DateTime semesterStart,
    int week,
    int dayOfWeek,
  ) {
    // Align semesterStart to Monday of its week.
    final monday = semesterStart.subtract(
      Duration(days: semesterStart.weekday - 1),
    );
    return DateTime(
      monday.year,
      monday.month,
      monday.day + (week - 1) * 7 + (dayOfWeek - 1),
    );
  }
}
