import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/course.dart';
import '../models/electricity_model.dart';
import '../models/zut_calendar.dart';

class ZutWidgetBridge {
  const ZutWidgetBridge._();

  static const _todayProvider = 'TodayScheduleWidgetProvider';
  static const _nextProvider = 'NextClassWidgetProvider';
  static const _elecProvider = 'ElectricityWidgetProvider';
  static const _combinedProvider = 'CombinedWidgetProvider';
  static const _catProvider = 'CampusCatWidgetProvider';

  static const _pkg = 'cn.edu.zut.zutclass.widget';

  static const List<({String id, String title, String size, String desc, String provider})>
  availableWidgets = [
    (
      id: 'today',
      title: '今日课表',
      size: '4×2',
      desc: '展示今日课程安排与当前周次',
      provider: _todayProvider,
    ),
    (
      id: 'next',
      title: '下节课倒计时',
      size: '2×2',
      desc: '一眼看清下节课时间与教室',
      provider: _nextProvider,
    ),
    (
      id: 'electricity',
      title: '宿舍电量',
      size: '2×2',
      desc: '剩余电量、日均耗电与预计可用天数',
      provider: _elecProvider,
    ),
    (
      id: 'combined',
      title: '课表 + 电量二合一',
      size: '4×2',
      desc: '左侧下一节课，右侧宿舍剩余电量',
      provider: _combinedProvider,
    ),
    (
      id: 'cat',
      title: '中工橘猫陪伴',
      size: '2×2',
      desc: '实时元气语录与放假倒计时',
      provider: _catProvider,
    ),
  ];

  static Future<void> syncAll({
    required List<Course> courses,
    required List<BellSlot> bells,
    required DateTime semesterStart,
    required ZutCampus campus,
    required ElectricityProfile electricity,
    required String catMessage,
    required int catPets,
    required String paletteName,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final now = DateTime.now();
      final week = ZutAcademicCalendar.weekNumberFor(semesterStart, now);
      final todayList = ScheduleAnalyzer.coursesForDay(
        courses,
        week,
        now.weekday,
      );
      final status = ScheduleAnalyzer.evaluate(
        todayCourses: todayList,
        bells: bells,
        now: now,
      );

      final items = todayList.take(4).map((c) {
        return '${c.timeRangeFor(bells)}  ${c.name}${c.room.isEmpty ? "" : " · ${c.room}"}';
      }).toList();

      final nextEvent = ZutAcademicCalendar.officialEvents
          .where((e) => e.daysUntil(now) >= 0)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      final countdownLine = nextEvent.isEmpty
          ? '新学期加油'
          : '距${nextEvent.first.title} ${nextEvent.first.daysUntil(now)} 天';

      final elecLatest = electricity.latest;
      final daysLeft = electricity.estimatedDaysLeft(now: now);
      final kwhText = elecLatest == null
          ? '--'
          : '${elecLatest.kwh.toStringAsFixed(1)} 度';
      final elecSub = daysLeft == null
          ? electricity.roomLabel
          : '${electricity.roomLabel} · 约可用 ${daysLeft.toStringAsFixed(0)} 天';

      final payload = jsonEncode({
        'weekLabel': '第$week周 · ${weekdayFullNames[now.weekday - 1]}',
        'campus': campus.label,
        'headline': status.headline,
        'detail': status.detail,
        'todayCount': todayList.length,
        'items': items,
        'kwh': kwhText,
        'elecSub': elecSub,
        'elecLow': electricity.isLow,
        'catMessage': catMessage,
        'catPets': catPets,
        'countdown': countdownLine,
        'palette': paletteName,
      });

      await HomeWidget.saveWidgetData<String>('zut_snapshot', payload);

      for (final provider in const [
        _todayProvider,
        _nextProvider,
        _elecProvider,
        _combinedProvider,
        _catProvider,
      ]) {
        await HomeWidget.updateWidget(
          androidName: provider,
          qualifiedAndroidName: '$_pkg.$provider',
        );
      }
    } catch (_) {
      // Ignore widget sync errors on unsupported environments.
    }
  }

  static Future<bool> pinWidget(String provider) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
      if (!supported) return false;
      await HomeWidget.requestPinWidget(
        qualifiedAndroidName: '$_pkg.$provider',
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
