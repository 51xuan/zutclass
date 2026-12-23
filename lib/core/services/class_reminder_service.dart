import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/course.dart';
import '../models/schedule_adjustment.dart';

class PlannedClassReminder {
  const PlannedClassReminder({
    required this.id,
    required this.triggerAt,
    required this.title,
    required this.body,
    required this.subText,
  });

  final int id;
  final DateTime triggerAt;
  final String title;
  final String body;
  final String subText;

  Map<String, Object> toPlatformMap() => {
    'id': id,
    'triggerAtMillis': triggerAt.millisecondsSinceEpoch,
    'title': title,
    'body': body,
    'subText': subText,
  };
}

class ClassReminderPlanner {
  const ClassReminderPlanner._();

  /// Computes upcoming pre-class reminders for the next [horizonDays] days,
  /// honoring statutory holiday skips, weekday makeup swaps, and per-session
  /// cancellations (`Course.isSkippedOn`).
  static List<PlannedClassReminder> buildUpcoming({
    required List<Course> courses,
    required List<BellSlot> bells,
    required DateTime semesterStart,
    required List<ScheduleAdjustment> adjustments,
    required int leadMinutes,
    required String campusLabel,
    DateTime? now,
    int horizonDays = 14,
  }) {
    if (courses.isEmpty || bells.isEmpty) return const [];
    final current = now ?? DateTime.now();
    final safeLead = leadMinutes.clamp(1, 180);
    final results = <PlannedClassReminder>[];

    for (var dayOffset = 0; dayOffset < horizonDays; dayOffset++) {
      final date = DateTime(
        current.year,
        current.month,
        current.day + dayOffset,
      );
      final resolved = ScheduleAdjustmentResolver.resolve(
        allCourses: courses,
        semesterStart: semesterStart,
        date: date,
        adjustments: adjustments,
      );
      if (resolved.courses.isEmpty) continue;

      for (final course in resolved.courses) {
        final startIdx = (course.startSection - 1).clamp(0, bells.length - 1);
        final startBell = bells[startIdx];
        final classStart = DateTime(
          date.year,
          date.month,
          date.day,
          startBell.startMinutes ~/ 60,
          startBell.startMinutes % 60,
        );
        final triggerAt = classStart.subtract(Duration(minutes: safeLead));
        if (!triggerAt.isAfter(current.add(const Duration(seconds: 10)))) {
          continue;
        }

        final roomPart = course.room.trim().isEmpty
            ? '教室待定'
            : course.room.trim();
        final sectionPart = course.startSection == course.endSection
            ? '第${course.startSection}节'
            : '第${course.startSection}-${course.endSection}节';
        final timeRange = course.timeRangeFor(bells);
        final title = '$safeLead 分钟后上课 · ${course.name}';
        final body = [
          timeRange,
          roomPart,
          sectionPart,
          if (course.teacher.trim().isNotEmpty) course.teacher.trim(),
        ].join(' · ');
        final subText = resolved.adjustment != null
            ? '中工课表 · ${resolved.adjustment!.summary}'
            : '中工课表 · $campusLabel';

        // Stable positive integer ID within Android PendingIntent range
        final id = 10000 +
            ((date.month * 100 + date.day) * 20) +
            (course.startSection.clamp(1, 15));

        results.add(
          PlannedClassReminder(
            id: id,
            triggerAt: triggerAt,
            title: title,
            body: body,
            subText: subText,
          ),
        );
      }
    }

    results.sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    return results.take(40).toList();
  }
}

class ClassReminderBridge {
  const ClassReminderBridge._();

  static const _channel = MethodChannel('cn.edu.zut.zutclass/reminders');

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static Future<bool> hasPermission() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('hasPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<int> scheduleReminders(
    List<PlannedClassReminder> items,
  ) async {
    if (!isSupported) return items.length;
    try {
      return await _channel.invokeMethod<int>('scheduleReminders', {
            'items': items.map((e) => e.toPlatformMap()).toList(),
          }) ??
          0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> cancelAll() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('cancelAll');
    } catch (_) {}
  }

  static Future<bool> sendTestNotification({
    required int leadMinutes,
    required String campusLabel,
  }) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('sendTestNotification', {
            'title': '$leadMinutes 分钟后上课 · 高等数学（测试提醒）',
            'body': '08:30-10:10 · 3号教学组团 302 · 第1-2节',
            'subText': '中工课表 · $campusLabel',
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
