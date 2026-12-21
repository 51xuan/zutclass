import 'course.dart';

class SemesterArchive {
  const SemesterArchive({
    required this.id,
    required this.name,
    required this.semesterStart,
    required this.courses,
    required this.savedAt,
  });

  final String id;
  final String name;
  final DateTime semesterStart;
  final List<Course> courses;
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'semesterStart': semesterStart.toIso8601String(),
    'courses': courses.map((e) => e.toJson()).toList(),
    'savedAt': savedAt.toIso8601String(),
  };

  factory SemesterArchive.fromJson(Map<String, dynamic> json) {
    final raw = json['courses'];
    return SemesterArchive(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? '历史学期'}',
      semesterStart:
          DateTime.tryParse('${json['semesterStart'] ?? ''}') ??
          DateTime(2026, 9, 7),
      courses: raw is List
          ? raw
                .whereType<Map>()
                .map((e) => Course.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      savedAt: DateTime.tryParse('${json['savedAt'] ?? ''}') ?? DateTime.now(),
    );
  }
}

class SemesterStats {
  const SemesterStats({
    required this.uniqueCourses,
    required this.totalCredits,
    required this.totalSessions,
    required this.earlyEightCount,
    required this.busiestWeekday,
    required this.topBuilding,
    required this.weekdaySessions,
  });

  final int uniqueCourses;
  final double totalCredits;
  final int totalSessions;
  final int earlyEightCount;
  final int busiestWeekday; // 1..7
  final String topBuilding;
  final List<int> weekdaySessions; // length 7

  static SemesterStats compute(List<Course> courses) {
    final active = courses.where((c) => !c.cancelled).toList();
    if (active.isEmpty) {
      return const SemesterStats(
        uniqueCourses: 0,
        totalCredits: 0,
        totalSessions: 0,
        earlyEightCount: 0,
        busiestWeekday: 1,
        topBuilding: '暂无',
        weekdaySessions: [0, 0, 0, 0, 0, 0, 0],
      );
    }

    final creditByCourse = <String, double>{};
    final dayCounts = List<int>.filled(7, 0);
    final buildingCounts = <String, int>{};
    var totalSessions = 0;
    var earlyEight = 0;

    for (final c in active) {
      creditByCourse.putIfAbsent(c.name, () => c.credit);
      final weekCount = c.weeks.isEmpty ? 16 : c.weeks.length;
      totalSessions += weekCount;
      dayCounts[c.dayOfWeek - 1] += weekCount;
      if (c.startSection == 1) {
        earlyEight += weekCount;
      }
      final b = _extractBuilding(c.room);
      if (b.isNotEmpty) {
        buildingCounts.update(b, (v) => v + weekCount, ifAbsent: () => weekCount);
      }
    }

    var busiestIdx = 0;
    for (var i = 1; i < 7; i++) {
      if (dayCounts[i] > dayCounts[busiestIdx]) busiestIdx = i;
    }

    var topBuilding = '暂无';
    var topCount = 0;
    buildingCounts.forEach((k, v) {
      if (v > topCount) {
        topCount = v;
        topBuilding = k;
      }
    });

    final totalCredits = creditByCourse.values.fold<double>(
      0,
      (sum, v) => sum + v,
    );

    return SemesterStats(
      uniqueCourses: creditByCourse.length,
      totalCredits: totalCredits,
      totalSessions: totalSessions,
      earlyEightCount: earlyEight,
      busiestWeekday: busiestIdx + 1,
      topBuilding: topBuilding,
      weekdaySessions: dayCounts,
    );
  }

  static String _extractBuilding(String room) {
    final r = room.trim();
    if (r.isEmpty) return '';
    final m = RegExp(
      r'([0-9一二三四五六七八九十]+号(?:教学)?组团楼?|[0-9一二三四五六七八九十]+号教学楼|实验楼|图书馆|田径场|体育馆)',
    ).firstMatch(r);
    if (m != null) return m.group(1)!;
    return r.split(RegExp(r'[\s(（]')).first;
  }
}
