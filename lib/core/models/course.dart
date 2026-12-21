import 'dart:math' as math;

enum ZutCampus {
  longhu('龙湖校区', '新郑市龙湖镇淮河路1号', 34.6118, 113.6946),
  zhongyuan('中原校区', '郑州市中原中路41号', 34.7495, 113.6068),
  hangkonggang('航空港校区', '郑州航空港经济综合实验区', 34.5582, 113.8414);

  const ZutCampus(this.label, this.address, this.latitude, this.longitude);

  final String label;
  final String address;
  final double latitude;
  final double longitude;

  static ZutCampus fromName(String? name) {
    for (final campus in values) {
      if (campus.name == name) return campus;
    }
    return ZutCampus.longhu;
  }
}

class BellSlot {
  const BellSlot({
    required this.section,
    required this.startMinutes,
    required this.endMinutes,
  });

  final int section;
  final int startMinutes;
  final int endMinutes;

  String get startText => formatClockMinutes(startMinutes);
  String get endText => formatClockMinutes(endMinutes);
  String get rangeText => '$startText-$endText';

  Map<String, dynamic> toJson() => {
    'section': section,
    'startMinutes': startMinutes,
    'endMinutes': endMinutes,
  };

  factory BellSlot.fromJson(Map<String, dynamic> json) => BellSlot(
    section: (json['section'] as num).toInt(),
    startMinutes: (json['startMinutes'] as num).toInt(),
    endMinutes: (json['endMinutes'] as num).toInt(),
  );

  BellSlot copyWith({int? startMinutes, int? endMinutes}) => BellSlot(
    section: section,
    startMinutes: startMinutes ?? this.startMinutes,
    endMinutes: endMinutes ?? this.endMinutes,
  );
}

String formatClockMinutes(int totalMinutes) {
  final clamped = totalMinutes.clamp(0, 23 * 60 + 59);
  final h = (clamped ~/ 60).toString().padLeft(2, '0');
  final m = (clamped % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// Official Zhongyuan University of Technology bell schedule from jwc.zut.edu.cn/fwxx/zxsjb.htm.
class ZutBellPresets {
  const ZutBellPresets._();

  static const List<BellSlot> longhu = [
    BellSlot(section: 1, startMinutes: 8 * 60 + 30, endMinutes: 9 * 60 + 15),
    BellSlot(section: 2, startMinutes: 9 * 60 + 25, endMinutes: 10 * 60 + 10),
    BellSlot(section: 3, startMinutes: 10 * 60 + 30, endMinutes: 11 * 60 + 15),
    BellSlot(section: 4, startMinutes: 11 * 60 + 25, endMinutes: 12 * 60 + 10),
    BellSlot(section: 5, startMinutes: 14 * 60, endMinutes: 14 * 60 + 45),
    BellSlot(section: 6, startMinutes: 14 * 60 + 55, endMinutes: 15 * 60 + 40),
    BellSlot(section: 7, startMinutes: 16 * 60, endMinutes: 16 * 60 + 45),
    BellSlot(section: 8, startMinutes: 16 * 60 + 55, endMinutes: 17 * 60 + 40),
    BellSlot(section: 9, startMinutes: 18 * 60, endMinutes: 18 * 60 + 45),
    BellSlot(section: 10, startMinutes: 18 * 60 + 55, endMinutes: 19 * 60 + 40),
  ];

  static const List<BellSlot> zhongyuan = [
    BellSlot(section: 1, startMinutes: 8 * 60, endMinutes: 8 * 60 + 45),
    BellSlot(section: 2, startMinutes: 8 * 60 + 55, endMinutes: 9 * 60 + 40),
    BellSlot(section: 3, startMinutes: 10 * 60, endMinutes: 10 * 60 + 45),
    BellSlot(section: 4, startMinutes: 10 * 60 + 55, endMinutes: 11 * 60 + 40),
    BellSlot(section: 5, startMinutes: 14 * 60 + 30, endMinutes: 15 * 60 + 15),
    BellSlot(section: 6, startMinutes: 15 * 60 + 25, endMinutes: 16 * 60 + 10),
    BellSlot(section: 7, startMinutes: 16 * 60 + 20, endMinutes: 17 * 60 + 5),
    BellSlot(section: 8, startMinutes: 17 * 60 + 15, endMinutes: 18 * 60),
    BellSlot(section: 9, startMinutes: 19 * 60, endMinutes: 19 * 60 + 40),
    BellSlot(section: 10, startMinutes: 19 * 60 + 50, endMinutes: 20 * 60 + 30),
  ];

  static List<BellSlot> forCampus(ZutCampus campus) {
    return switch (campus) {
      ZutCampus.longhu => List<BellSlot>.from(longhu),
      ZutCampus.zhongyuan => List<BellSlot>.from(zhongyuan),
      ZutCampus.hangkonggang => List<BellSlot>.from(longhu),
    };
  }
}

class Course {
  const Course({
    required this.id,
    required this.name,
    required this.teacher,
    required this.room,
    required this.dayOfWeek,
    required this.startSection,
    required this.endSection,
    required this.weeks,
    this.note = '',
    this.colorIndex = 0,
    this.cancelled = false,
    this.credit = 0,
  });

  final String id;
  final String name;
  final String teacher;
  final String room;
  final int dayOfWeek; // 1 (Mon) .. 7 (Sun)
  final int startSection; // 1..10
  final int endSection; // 1..10
  final List<int> weeks;
  final String note;
  final int colorIndex;
  final bool cancelled;
  final double credit;

  int get span => math.max(1, endSection - startSection + 1);

  bool occursInWeek(int week) => weeks.isEmpty || weeks.contains(week);

  String get weeksLabel => formatWeeks(weeks);

  String timeRangeFor(List<BellSlot> bells) {
    if (bells.isEmpty) return '$startSection-$endSection节';
    final startSlot = bells.firstWhere(
      (b) => b.section == startSection,
      orElse: () => bells.first,
    );
    final endSlot = bells.firstWhere(
      (b) => b.section == endSection,
      orElse: () => bells.last,
    );
    return '${startSlot.startText}-${endSlot.endText}';
  }

  (int start, int end) minuteBoundsFor(List<BellSlot> bells) {
    final startSlot = bells.firstWhere(
      (b) => b.section == startSection,
      orElse: () => bells.first,
    );
    final endSlot = bells.firstWhere(
      (b) => b.section == endSection,
      orElse: () => bells.last,
    );
    return (startSlot.startMinutes, endSlot.endMinutes);
  }

  Course copyWith({
    String? id,
    String? name,
    String? teacher,
    String? room,
    int? dayOfWeek,
    int? startSection,
    int? endSection,
    List<int>? weeks,
    String? note,
    int? colorIndex,
    bool? cancelled,
    double? credit,
  }) {
    return Course(
      id: id ?? this.id,
      name: name ?? this.name,
      teacher: teacher ?? this.teacher,
      room: room ?? this.room,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startSection: startSection ?? this.startSection,
      endSection: endSection ?? this.endSection,
      weeks: weeks ?? this.weeks,
      note: note ?? this.note,
      colorIndex: colorIndex ?? this.colorIndex,
      cancelled: cancelled ?? this.cancelled,
      credit: credit ?? this.credit,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'teacher': teacher,
    'room': room,
    'dayOfWeek': dayOfWeek,
    'startSection': startSection,
    'endSection': endSection,
    'weeks': weeks,
    'note': note,
    'colorIndex': colorIndex,
    'cancelled': cancelled,
    'credit': credit,
  };

  factory Course.fromJson(Map<String, dynamic> json) {
    final rawWeeks = json['weeks'];
    final weeks = rawWeeks is List
        ? rawWeeks.map((e) => (e as num).toInt()).toSet().toList()
        : <int>[];
    weeks.sort();
    return Course(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      teacher: '${json['teacher'] ?? ''}',
      room: '${json['room'] ?? ''}',
      dayOfWeek: ((json['dayOfWeek'] as num?)?.toInt() ?? 1).clamp(1, 7),
      startSection: ((json['startSection'] as num?)?.toInt() ?? 1).clamp(1, 12),
      endSection: ((json['endSection'] as num?)?.toInt() ?? 2).clamp(1, 12),
      weeks: weeks,
      note: '${json['note'] ?? ''}',
      colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
      cancelled: json['cancelled'] == true,
      credit: (json['credit'] as num?)?.toDouble() ?? 0,
    );
  }
}

String formatWeeks(List<int> input) {
  if (input.isEmpty) return '全学期';
  final sorted = input.toSet().toList()..sort();
  if (sorted.length == 1) return '第${sorted.first}周';

  // Detect pure odd or even contiguous sequences
  final isStep2 =
      sorted.length >= 3 &&
      List.generate(
        sorted.length - 1,
        (i) => sorted[i + 1] - sorted[i] == 2,
      ).every((ok) => ok);
  if (isStep2) {
    final tag = sorted.first.isOdd ? '单周' : '双周';
    return '${sorted.first}-${sorted.last}$tag';
  }

  final parts = <String>[];
  var start = sorted.first;
  var prev = sorted.first;
  for (var i = 1; i < sorted.length; i++) {
    if (sorted[i] == prev + 1) {
      prev = sorted[i];
    } else {
      parts.add(start == prev ? '$start' : '$start-$prev');
      start = sorted[i];
      prev = sorted[i];
    }
  }
  parts.add(start == prev ? '$start' : '$start-$prev');
  return '${parts.join(', ')}周';
}

enum ClassPhase { ongoing, upcoming, finished, empty }

class LiveClassStatus {
  const LiveClassStatus({
    required this.phase,
    required this.headline,
    required this.detail,
    this.course,
    this.remainingMinutes = 0,
    this.progress = 0,
  });

  final ClassPhase phase;
  final String headline;
  final String detail;
  final Course? course;
  final int remainingMinutes;
  final double progress;
}

class ScheduleAnalyzer {
  const ScheduleAnalyzer._();

  static List<Course> coursesForDay(
    List<Course> all,
    int week,
    int dayOfWeek,
  ) {
    final list = all
        .where((c) => c.dayOfWeek == dayOfWeek && c.occursInWeek(week))
        .toList();
    list.sort((a, b) => a.startSection.compareTo(b.startSection));
    return list;
  }

  static LiveClassStatus evaluate({
    required List<Course> todayCourses,
    required List<BellSlot> bells,
    required DateTime now,
  }) {
    final active = todayCourses.where((c) => !c.cancelled).toList();
    if (active.isEmpty) {
      return const LiveClassStatus(
        phase: ClassPhase.empty,
        headline: '今天没有安排课程',
        detail: '可以去图书馆自习，或者看看待办清单',
      );
    }

    final nowMin = now.hour * 60 + now.minute;
    for (final course in active) {
      final (start, end) = course.minuteBoundsFor(bells);
      if (nowMin >= start && nowMin < end) {
        final total = math.max(1, end - start);
        final elapsed = nowMin - start;
        final left = end - nowMin;
        return LiveClassStatus(
          phase: ClassPhase.ongoing,
          headline: '正在上课 · ${course.name}',
          detail: '距下课还有 $left 分钟 · ${course.room.isEmpty ? "教室待定" : course.room}',
          course: course,
          remainingMinutes: left,
          progress: (elapsed / total).clamp(0.0, 1.0),
        );
      }
      if (nowMin < start) {
        final until = start - nowMin;
        final hours = until ~/ 60;
        final mins = until % 60;
        final untilText = hours > 0 ? '$hours小时$mins分钟' : '$mins分钟';
        return LiveClassStatus(
          phase: ClassPhase.upcoming,
          headline: '下节 · ${course.name}',
          detail:
              '$untilText后上课 (${course.timeRangeFor(bells)}) · ${course.room.isEmpty ? "教室待定" : course.room}',
          course: course,
          remainingMinutes: until,
        );
      }
    }

    return LiveClassStatus(
      phase: ClassPhase.finished,
      headline: '今日 ${active.length} 节课已全部结束',
      detail: '辛苦啦，记得看看明天的课表和宿舍电量',
    );
  }
}

const weekdayShortNames = ['一', '二', '三', '四', '五', '六', '日'];
const weekdayFullNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
