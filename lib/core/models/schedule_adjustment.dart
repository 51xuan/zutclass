import 'course.dart';
import 'zut_calendar.dart';

enum AdjustmentKind { holidayOff, swapWeekday }

/// Statutory holiday suspension or makeup-day weekday swap
/// (e.g. "Saturday Oct 10 follows Wednesday's schedule").
class ScheduleAdjustment {
  const ScheduleAdjustment({
    required this.dateKey,
    required this.kind,
    this.targetWeekday,
    this.note = '',
  });

  /// Civil date key formatted as `YYYY-MM-DD`.
  final String dateKey;
  final AdjustmentKind kind;

  /// When [kind] is [AdjustmentKind.swapWeekday], which weekday (1..7) to follow.
  final int? targetWeekday;
  final String note;

  static String keyOf(DateTime d) {
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${pad(d.month)}-${pad(d.day)}';
  }

  String get summary {
    if (kind == AdjustmentKind.holidayOff) {
      return note.isEmpty ? '全天放假停课' : '$note（放假停课）';
    }
    final w = weekdayFullNames[((targetWeekday ?? 1).clamp(1, 7)) - 1];
    return note.isEmpty ? '按$w课表补课' : '$note（按$w补课）';
  }

  Map<String, dynamic> toJson() => {
    'dateKey': dateKey,
    'kind': kind.name,
    'targetWeekday': targetWeekday,
    'note': note,
  };

  factory ScheduleAdjustment.fromJson(Map<String, dynamic> json) =>
      ScheduleAdjustment(
        dateKey: '${json['dateKey'] ?? ''}',
        kind: AdjustmentKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => AdjustmentKind.holidayOff,
        ),
        targetWeekday: (json['targetWeekday'] as num?)?.toInt(),
        note: '${json['note'] ?? ''}',
      );
}

class AdjustedDayResult {
  const AdjustedDayResult({
    required this.courses,
    this.adjustment,
  });

  final List<Course> courses;
  final ScheduleAdjustment? adjustment;
}

class ScheduleAdjustmentResolver {
  const ScheduleAdjustmentResolver._();

  static AdjustedDayResult resolve({
    required List<Course> allCourses,
    required DateTime semesterStart,
    required DateTime date,
    required List<ScheduleAdjustment> adjustments,
  }) {
    final key = ScheduleAdjustment.keyOf(date);
    ScheduleAdjustment? match;
    for (final adj in adjustments) {
      if (adj.dateKey == key) {
        match = adj;
        break;
      }
    }

    final week = ZutAcademicCalendar.weekNumberFor(semesterStart, date);
    if (match == null) {
      return AdjustedDayResult(
        courses: ScheduleAnalyzer.coursesForDay(allCourses, week, date.weekday),
      );
    }

    if (match.kind == AdjustmentKind.holidayOff) {
      return AdjustedDayResult(courses: const [], adjustment: match);
    }

    final targetDay = (match.targetWeekday ?? date.weekday).clamp(1, 7);
    return AdjustedDayResult(
      courses: ScheduleAnalyzer.coursesForDay(allCourses, week, targetDay),
      adjustment: match,
    );
  }
}
