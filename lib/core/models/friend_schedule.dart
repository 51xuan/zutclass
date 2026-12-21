import 'dart:convert';

import 'course.dart';

class FriendSchedule {
  const FriendSchedule({
    required this.id,
    required this.nickname,
    required this.courses,
    required this.importedAt,
  });

  final String id;
  final String nickname;
  final List<Course> courses;
  final DateTime importedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nickname': nickname,
    'courses': courses.map((e) => e.toJson()).toList(),
    'importedAt': importedAt.toIso8601String(),
  };

  factory FriendSchedule.fromJson(Map<String, dynamic> json) {
    final raw = json['courses'];
    return FriendSchedule(
      id: '${json['id'] ?? ''}',
      nickname: '${json['nickname'] ?? '好友'}',
      courses: raw is List
          ? raw
                .whereType<Map>()
                .map((e) => Course.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      importedAt:
          DateTime.tryParse('${json['importedAt'] ?? ''}') ?? DateTime.now(),
    );
  }
}

class CommonFreeSlot {
  const CommonFreeSlot({
    required this.dayOfWeek,
    required this.startSection,
    required this.endSection,
  });

  final int dayOfWeek;
  final int startSection;
  final int endSection;

  String get label =>
      '${weekdayFullNames[dayOfWeek - 1]} 第$startSection-$endSection节';
}

class FriendShareCodec {
  const FriendShareCodec._();

  static const prefix = 'ZUT1:';

  static String encode({
    required String nickname,
    required List<Course> courses,
    bool hideCourseName = false,
    bool hideRoom = false,
    bool hideTeacher = true,
  }) {
    final payload = {
      'v': 1,
      'n': nickname.trim().isEmpty ? '中工同学' : nickname.trim(),
      'c': courses
          .map(
            (c) => {
              'n': hideCourseName ? '有课' : c.name,
              'r': hideRoom ? '' : c.room,
              't': hideTeacher ? '' : c.teacher,
              'd': c.dayOfWeek,
              's': c.startSection,
              'e': c.endSection,
              'w': c.weeks,
            },
          )
          .toList(),
    };
    final bytes = utf8.encode(jsonEncode(payload));
    return '$prefix${base64Url.encode(bytes)}';
  }

  static FriendSchedule decode(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith(prefix)) {
      throw const FormatException('分享口令格式无效（需以 ZUT1: 开头）');
    }
    final encoded = trimmed.substring(prefix.length).trim();
    final decoded = jsonDecode(utf8.decode(base64Url.decode(encoded)));
    if (decoded is! Map) {
      throw const FormatException('分享口令内容解析失败');
    }
    final map = Map<String, dynamic>.from(decoded);
    final nickname = '${map['n'] ?? '中工好友'}'.trim();
    final rawCourses = map['c'];
    if (rawCourses is! List) {
      throw const FormatException('分享口令缺少课程数据');
    }
    final courses = <Course>[];
    var idx = 0;
    for (final item in rawCourses) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      final weeks = (m['w'] is List)
          ? (m['w'] as List).map((e) => (e as num).toInt()).toList()
          : <int>[];
      courses.add(
        Course(
          id: 'friend_${idx++}',
          name: '${m['n'] ?? '有课'}',
          room: '${m['r'] ?? ''}',
          teacher: '${m['t'] ?? ''}',
          dayOfWeek: ((m['d'] as num?)?.toInt() ?? 1).clamp(1, 7),
          startSection: ((m['s'] as num?)?.toInt() ?? 1).clamp(1, 10),
          endSection: ((m['e'] as num?)?.toInt() ?? 2).clamp(1, 10),
          weeks: weeks,
          colorIndex: idx % 8,
        ),
      );
    }
    return FriendSchedule(
      id: 'f_${DateTime.now().millisecondsSinceEpoch}',
      nickname: nickname.isEmpty ? '中工好友' : nickname,
      courses: courses,
      importedAt: DateTime.now(),
    );
  }

  /// Finds all 2-section blocks (1-2, 3-4, 5-6, 7-8, 9-10) in [week]
  /// where every schedule in [allSchedules] has zero courses.
  static List<CommonFreeSlot> findCommonFreeSlots({
    required List<List<Course>> allSchedules,
    required int week,
    int maxSection = 10,
  }) {
    final result = <CommonFreeSlot>[];
    for (var day = 1; day <= 7; day++) {
      for (var start = 1; start <= maxSection; start += 2) {
        final end = (start + 1).clamp(1, maxSection);
        var everyoneFree = true;
        for (final schedule in allSchedules) {
          final busy = schedule.any(
            (c) =>
                !c.cancelled &&
                c.dayOfWeek == day &&
                c.occursInWeek(week) &&
                c.startSection <= end &&
                c.endSection >= start,
          );
          if (busy) {
            everyoneFree = false;
            break;
          }
        }
        if (everyoneFree) {
          result.add(
            CommonFreeSlot(
              dayOfWeek: day,
              startSection: start,
              endSection: end,
            ),
          );
        }
      }
    }
    return result;
  }
}
