import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zutclass/core/models/course.dart';
import 'package:zutclass/core/models/electricity_model.dart';
import 'package:zutclass/core/models/exam_model.dart';
import 'package:zutclass/core/models/friend_schedule.dart';
import 'package:zutclass/core/models/grade_model.dart';
import 'package:zutclass/core/models/idle_classroom_model.dart';
import 'package:zutclass/core/models/pickup_model.dart';
import 'package:zutclass/core/models/schedule_adjustment.dart';
import 'package:zutclass/core/models/semester_stats.dart';
import 'package:zutclass/core/models/zut_calendar.dart';
import 'package:zutclass/core/services/class_reminder_service.dart';
import 'package:zutclass/data/zut_electricity_service.dart';
import 'package:zutclass/data/zut_jw_parser.dart';

void main() {
  group('ZutBellPresets', () {
    test('matches official ZUT Longhu and Zhongyuan bell schedules', () {
      expect(ZutBellPresets.longhu.first.startText, '08:30');
      expect(ZutBellPresets.longhu[1].endText, '10:10');
      expect(ZutBellPresets.longhu[8].startText, '18:00');
      expect(ZutBellPresets.longhu[9].endText, '19:40');

      expect(ZutBellPresets.zhongyuan.first.startText, '08:00');
      expect(ZutBellPresets.zhongyuan[1].endText, '09:40');
      expect(ZutBellPresets.zhongyuan[8].startText, '19:00');
      expect(ZutBellPresets.zhongyuan[9].endText, '20:30');
    });
  });

  group('ZutJwParser', () {
    test('parses Wisedu Ehall xskcb JSON with bitmask and Chinese weeks', () {
      final sample = jsonEncode({
        'datas': {
          'xskcb': {
            'rows': [
              {
                'KCM': '数据结构',
                'SKJS': '张教授',
                'JASMC': '3号教学组团 302',
                'SKXQ': 2,
                'KSJC': 1,
                'JSJC': 2,
                'SKZC': '1111111100000000',
                'XF': '3.5',
              },
              {
                'KCM': '大学物理实验',
                'SKJS': '李老师',
                'JASMC': '实验楼 203',
                'SKXQ': 4,
                'KSJC': 5,
                'JSJC': 6,
                'ZCMC': '1-15周(单)',
              },
            ],
          },
        },
      });

      final courses = ZutJwParser.parseWiseduJson(sample);
      expect(courses, hasLength(2));
      expect(courses[0].name, '数据结构');
      expect(courses[0].weeks, [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(courses[0].credit, 3.5);
      expect(courses[1].weeks, [1, 3, 5, 7, 9, 11, 13, 15]);
    });

    test('parses WakeUp CSV and exports valid ICS', () {
      const csv = '''
课程名称,星期,开始节数,结束节数,老师,地点,周数
高等数学,1,1,2,王老师,2号教学组团 201,1-16周
''';
      final courses = ZutJwParser.parseWakeUpCsv(csv);
      expect(courses, hasLength(1));
      expect(courses.first.room, '2号教学组团 201');
      expect(courses.first.weeks.length, 16);

      final ics = ZutJwParser.exportIcs(
        courses: courses,
        bells: ZutBellPresets.longhu,
        semesterStart: DateTime(2026, 9, 7),
        calendarName: 'ZUT Test',
      );
      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('SUMMARY:高等数学'));
      expect(ics, contains('DTSTART;TZID=Asia/Shanghai:20260907T083000'));
    });
  });

  group('ZutAcademicCalendar', () {
    test('calculates official 2026-2027 semester weeks accurately', () {
      final start = DateTime(2026, 9, 7);
      expect(ZutAcademicCalendar.weekNumberFor(start, DateTime(2026, 9, 7)), 1);
      expect(ZutAcademicCalendar.weekNumberFor(start, DateTime(2026, 9, 14)), 2);
      expect(
        ZutAcademicCalendar.dateForWeekDay(start, 2, 3),
        DateTime(2026, 9, 16),
      );
    });
  });

  group('ElectricityProfile & ZutElectricityService', () {
    test('computes daily usage ignoring recharge jumps', () {
      final base = DateTime(2026, 12, 10, 12);
      final profile = ElectricityProfile(
        readings: [
          ElectricityReading(kwh: 50, recordedAt: base),
          ElectricityReading(
            kwh: 40,
            recordedAt: base.add(const Duration(days: 2)),
          ),
          ElectricityReading(
            kwh: 90,
            recordedAt: base.add(const Duration(days: 3)),
            isRecharge: true,
          ),
          ElectricityReading(
            kwh: 80,
            recordedAt: base.add(const Duration(days: 5)),
          ),
        ],
      );
      final avg = profile.averageDailyUsage(
        days: 10,
        now: base.add(const Duration(days: 5)),
      );
      expect(avg, isNotNull);
      expect(avg!, closeTo(5.0, 0.05));
    });

    test('extracts kWh from JSON and HTML formats', () {
      expect(
        ZutElectricityService.extractKwhFromResponse(
          '{"code":0,"data":{"surplus":"36.8"}}',
        ),
        36.8,
      );
      expect(
        ZutElectricityService.extractKwhFromResponse(
          '<div left-degree="24.5"></div>',
        ),
        24.5,
      );
    });
  });

  group('FriendShareCodec', () {
    test('encodes with privacy options and finds common free slots', () {
      const myCourses = [
        Course(
          id: '1',
          name: '编译原理',
          teacher: '赵老师',
          room: '3号组团 401',
          dayOfWeek: 1,
          startSection: 1,
          endSection: 2,
          weeks: [1, 2],
        ),
      ];
      final code = FriendShareCodec.encode(
        nickname: '小王',
        courses: myCourses,
        hideCourseName: true,
        hideRoom: true,
      );
      final decoded = FriendShareCodec.decode(code);
      expect(decoded.nickname, '小王');
      expect(decoded.courses.first.name, '有课');
      expect(decoded.courses.first.room, '');

      final free = FriendShareCodec.findCommonFreeSlots(
        allSchedules: [myCourses, decoded.courses],
        week: 1,
      );
      expect(
        free.any((s) => s.dayOfWeek == 1 && s.startSection == 1),
        isFalse,
      );
      expect(
        free.any((s) => s.dayOfWeek == 1 && s.startSection == 3),
        isTrue,
      );
    });
  });

  group('GradeParser & GpaSummary', () {
    test('parses Wisedu grades and calculates weighted GPA & simulation', () {
      final raw = jsonEncode({
        'datas': {
          'xscjcx': {
            'rows': [
              {
                'KCM': '计算机组成原理',
                'XNXQDM': '2025-2026-2',
                'XF': '4.0',
                'ZCJ': '90',
                'XFJD': '4.0',
              },
              {
                'KCM': 'TCP/IP原理与应用',
                'XNXQDM': '2026-2027-1',
                'XF': '2.0',
                'ZCJ': '80',
              },
            ],
          },
        },
      });
      final grades = GradeParser.parseWiseduJson(raw);
      expect(grades, hasLength(2));
      expect(
        grades.firstWhere((g) => g.courseName == 'TCP/IP原理与应用').gpa,
        closeTo(3.0, 0.01),
      );

      final summary = GpaSummary.compute(grades);
      expect(summary.totalCredits, closeTo(6.0, 0.01));
      expect(summary.weightedGpa, closeTo(22.0 / 6.0, 0.02));
      expect(summary.byTerm, hasLength(2));

      final sim = summary.simulate(addedCredits: 6.0, targetGpa: 4.0);
      expect(sim, greaterThan(summary.weightedGpa));
    });

    test('normalizes credit*gpa XFJD values and deduplicates multi-term merges', () {
      final raw = jsonEncode([
        {
          'KCM': '高等数学',
          'XNXQDM': '2024-2025-1',
          'XF': '4.0',
          'ZCJ': '90',
          'XFJD': '16.0', // credit * gpa (4.0 * 4.0)
        },
        {
          'KCM': '高等数学',
          'XNXQDM': '2024-2025-1',
          'XF': '4.0',
          'ZCJ': '90',
          'XFJD': '16.0',
        },
        {
          'KCM': '线性代数',
          'XNXQDM': '2024-2025-2',
          'XF': '3.0',
          'ZCJ': '85',
          'XFJD': '3.5',
        },
      ]);
      final grades = GradeParser.parseWiseduJson(raw);
      expect(grades, hasLength(2));
      // Newest term sorted first
      expect(grades.first.term, '2024-2025-2');
      expect(grades.last.gpa, closeTo(4.0, 0.01));
    });
  });

  group('ExamParser, ScheduleAdjustment & PickupSmsParser', () {
    test('parses official Wisedu exams and computes countdown date', () {
      final raw = jsonEncode([
        {
          'KCM': '操作系统',
          'KSSJ': '2027-01-08 09:00-11:00',
          'JASMC': '3号教学组团 402',
          'ZWH': '18',
        },
      ]);
      final exams = ExamParser.parseWiseduJson(raw);
      expect(exams, hasLength(1));
      expect(exams.first.seatNo, '18');
      expect(exams.first.startDate, DateTime(2027, 1, 8));
    });

    test('resolves holiday-off and weekday-swap adjustments', () {
      const wedCourse = Course(
        id: 'w1',
        name: '数字逻辑',
        teacher: '周老师',
        room: '2号教学组团 305',
        dayOfWeek: 3,
        startSection: 1,
        endSection: 2,
        weeks: [1, 2, 3, 4, 5],
      );
      final semesterStart = DateTime(2026, 9, 7);
      final saturday = DateTime(2026, 9, 12); // Week 1 Saturday
      final swap = ScheduleAdjustment(
        dateKey: ScheduleAdjustment.keyOf(saturday),
        kind: AdjustmentKind.swapWeekday,
        targetWeekday: 3,
        note: '国庆补课',
      );
      final resolved = ScheduleAdjustmentResolver.resolve(
        allCourses: const [wedCourse],
        semesterStart: semesterStart,
        date: saturday,
        adjustments: [swap],
      );
      expect(resolved.courses, hasLength(1));
      expect(resolved.courses.first.name, '数字逻辑');
    });

    test('parses Chinese express pickup SMS accurately', () {
      final item = PickupSmsParser.parse(
        '【菜鸟驿站】您的顺丰包裹已到中原工学院南苑驿站，请凭取件码 12-3-4567 领取。',
      );
      expect(item.code, '12-3-4567');
      expect(item.courier, '顺丰');
      expect(item.station, contains('南苑驿站'));
    });

    test('computes semester early-8 count and top building', () {
      const list = [
        Course(
          id: '1',
          name: '高数',
          teacher: '王',
          room: '3号教学组团 302',
          dayOfWeek: 1,
          startSection: 1,
          endSection: 2,
          weeks: [1, 2, 3, 4],
          credit: 4,
        ),
        Course(
          id: '2',
          name: '英语',
          teacher: '李',
          room: '3号教学组团 405',
          dayOfWeek: 1,
          startSection: 5,
          endSection: 6,
          weeks: [1, 2],
          credit: 2,
        ),
      ];
      final stats = SemesterStats.compute(list);
      expect(stats.earlyEightCount, 4);
      expect(stats.topBuilding, '3号教学组团');
      expect(stats.busiestWeekday, 1);
      expect(stats.totalCredits, 6);
    });
  });

  group('ECampusElectricity port & IdleClassroomSnapshot', () {
    test('normalizes raw Cookie string to shiroJID token', () {
      expect(
        ZutElectricityService.normalizeShiroJID(
          'foo=1; shiroJID=abc-123-xyz; path=/',
        ),
        'abc-123-xyz',
      );
      expect(
        ZutElectricityService.normalizeShiroJID('  token-999  '),
        'token-999',
      );
    });

    test('queries ECampus hierarchy, surplus, and handles 233/598 errors', () async {
      http.Response utf8Json(Object obj) => http.Response.bytes(
        utf8.encode(jsonEncode(obj)),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );

      final client = MockClient((req) async {
        expect(req.headers['Cookie'], 'shiroJID=demo-token');
        final path = req.url.path;
        if (path.endsWith('/getCoutomConfig')) {
          return utf8Json({
            'success': true,
            'data': {'schoolCode': '10465', 'schoolName': '中原工学院'},
          });
        }
        if (path.endsWith('/queryBind')) {
          return utf8Json({
            'success': true,
            'rows': [
              {
                'areaId': 'A1',
                'areaName': '龙湖校区',
                'buildingCode': 'B10',
                'buildingName': '南苑10号楼',
                'floorCode': 'F5',
                'floorName': '5层',
                'roomCode': 'R512',
                'displayRoomName': '南苑10号楼-512',
              },
            ],
          });
        }
        if (path.endsWith('/queryISIMSRoomSurplus') ||
            path.endsWith('/queryRoomSurplus')) {
          return utf8Json({
            'success': true,
            'data': {
              'surplus': 46.8,
              'amount': 28.08,
              'displayRoomName': '南苑10号楼-512',
            },
          });
        }
        return utf8Json({'success': false, 'statusCode': 233});
      });

      final school = await ZutElectricityService.fetchSchoolInfo(
        shiroJID: 'demo-token',
        client: client,
      );
      expect(school.schoolName, '中原工学院');

      // Auto-discovers bound dorm when only shiroJID is filled
      const profile = ElectricityProfile(ecProxyUrl: '', shiroJID: 'demo-token');
      final res = await ZutElectricityService.fetchFromProfile(
        profile,
        client: client,
      );
      expect(res.kwh, closeTo(46.8, 0.01));
      expect(res.roomName, '南苑10号楼-512');

      // Token expired (statusCode 233)
      final expiredClient = MockClient(
        (_) async => utf8Json({'success': false, 'statusCode': 233, 'message': ''}),
      );
      await expectLater(
        () => ZutElectricityService.queryAreas(
          shiroJID: 'expired',
          client: expiredClient,
        ),
        throwsA(
          isA<ECampusException>().having(
            (e) => e.statusCode,
            'statusCode',
            233,
          ),
        ),
      );

      // Non-JSON / container error (598)
      final htmlClient = MockClient(
        (_) async => http.Response.bytes(
          utf8.encode('<html>容器不存在</html>'),
          200,
          headers: const {'content-type': 'text/html; charset=utf-8'},
        ),
      );
      await expectLater(
        () => ZutElectricityService.queryAreas(
          shiroJID: 'expired',
          client: htmlClient,
        ),
        throwsA(
          isA<ECampusException>().having(
            (e) => e.statusCode,
            'statusCode',
            598,
          ),
        ),
      );
    });

    test('filters extracted ZUT idle classrooms by section range', () {
      final snap = IdleClassroomSnapshot.fromJson({
        'buildingName': '龙湖校区3号教学楼',
        'dateText': '2026年12月23日',
        'fetchedAt': '2026-12-23T13:20:00',
        'rooms': [
          {
            'name': '3号教学楼0102',
            'busySections': [
              true, true, true, false,
              true, true, true, true,
              false, false,
            ],
          },
          {
            'name': '3号教学楼0102右',
            'busySections': [
              false, false, false, false,
              false, false, false, false,
              false, false,
            ],
          },
        ],
      });
      expect(snap.freeRoomsForRange(1, 2), hasLength(1));
      expect(snap.freeRoomsForRange(1, 2).first.name, '3号教学楼0102右');
      expect(snap.freeRoomsForRange(9, 10), hasLength(2));
    });

    test('parses 易校园 electricity screenshot OCR text accurately', () {
      const sample1 = '''
17:58 5G 66%
电费充值
龙湖校区南苑10号楼512
照明电
剩余电量
42.68
度
充值金额
20元  50元  100元  200元
''';
      final r1 = ZutElectricityService.parseElectricityOcrText(sample1);
      expect(r1.kwh, closeTo(42.68, 0.01));
      expect(r1.unit, '度');
      expect(r1.meterHint, '照明电');
      expect(r1.roomHint, contains('南苑10号楼512'));

      const sample2 = '''
13:20
空调电表 · 南苑8号楼 304
剩余电费: 35.40元
立即缴费 50元 100元
''';
      final r2 = ZutElectricityService.parseElectricityOcrText(sample2);
      expect(r2.kwh, closeTo(35.40, 0.01));
      expect(r2.unit, '元');
      expect(r2.meterHint, '空调电');
      expect(r2.roomHint, contains('南苑8号楼 304'));
    });

    test('supports Plan 3 relay proxy without local shiroJID', () async {
      http.Response utf8Json(Object obj) => http.Response.bytes(
        utf8.encode(jsonEncode(obj)),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );

      final client = MockClient((req) async {
        if (req.url.path == '/health') {
          return utf8Json({
            'ok': true,
            'configured': true,
            'schoolCode': '10465',
            'schoolName': '中原工学院',
          });
        }
        if (req.url.path == '/api/areas') {
          return utf8Json({
            'ok': true,
            'rows': [
              {'code': 'N1', 'name': '龙湖校区北苑'},
              {'code': 'S1', 'name': '龙湖校区南苑'},
            ],
          });
        }
        if (req.url.path == '/api/surplus') {
          expect(req.url.queryParameters['roomCode'], 'B512');
          return utf8Json({
            'ok': true,
            'surplus': 53.2,
            'amount': 31.92,
            'roomName': '北苑7#-B512照明',
          });
        }
        return utf8Json({'ok': false, 'message': 'not found'});
      });

      final info = await ZutElectricityService.checkProxyHealth(
        proxyUrl: 'https://zut-elec.example.workers.dev/',
        client: client,
      );
      expect(info.schoolName, '中原工学院');

      final areas = await ZutElectricityService.queryAreas(
        proxyUrl: 'https://zut-elec.example.workers.dev',
        client: client,
      );
      expect(areas, hasLength(2));
      expect(areas.first.name, '龙湖校区北苑');

      const profile = ElectricityProfile(
        ecProxyUrl: 'https://zut-elec.example.workers.dev',
        ecAreaId: 'N1',
        ecBuildingCode: 'B7L',
        ecFloorCode: 'F5',
        ecRoomCode: 'B512',
      );
      final res = await ZutElectricityService.fetchFromProfile(
        profile,
        client: client,
      );
      expect(res.kwh, closeTo(53.2, 0.01));
      expect(res.roomName, '北苑7#-B512照明');
    });

    test('plans upcoming pre-class reminders respecting lead time and holidays', () {
      final semesterStart = DateTime(2026, 9, 7); // Week 1 Monday
      const courses = [
        Course(
          id: 'c1',
          name: '高等数学',
          teacher: '王老师',
          room: '3号教学组团 302',
          dayOfWeek: 1,
          startSection: 1,
          endSection: 2,
          weeks: [1, 2],
        ),
        Course(
          id: 'c2',
          name: '大学英语',
          teacher: '李老师',
          room: '4号教学楼 210',
          dayOfWeek: 2,
          startSection: 5,
          endSection: 6,
          weeks: [1, 2],
        ),
      ];
      // Mark Tuesday (2026-09-08) as holiday off so only Monday class triggers
      final holidayOff = ScheduleAdjustment(
        dateKey: ScheduleAdjustment.keyOf(DateTime(2026, 9, 8)),
        kind: AdjustmentKind.holidayOff,
        note: '放假测试',
      );
      final planned = ClassReminderPlanner.buildUpcoming(
        courses: courses,
        bells: ZutBellPresets.longhu,
        semesterStart: semesterStart,
        adjustments: [holidayOff],
        leadMinutes: 15,
        campusLabel: '龙湖校区',
        now: DateTime(2026, 9, 7, 7, 0),
        horizonDays: 3,
      );
      expect(planned, hasLength(1));
      expect(planned.first.title, '15 分钟后上课 · 高等数学');
      expect(planned.first.triggerAt, DateTime(2026, 9, 7, 8, 15));
      expect(planned.first.body, contains('3号教学组团 302'));

      // Custom arbitrary lead minutes (e.g., 42 minutes)
      final customPlanned = ClassReminderPlanner.buildUpcoming(
        courses: courses,
        bells: ZutBellPresets.longhu,
        semesterStart: semesterStart,
        adjustments: [holidayOff],
        leadMinutes: 42,
        campusLabel: '龙湖校区',
        now: DateTime(2026, 9, 7, 7, 0),
        horizonDays: 3,
      );
      expect(customPlanned, hasLength(1));
      expect(customPlanned.first.title, '42 分钟后上课 · 高等数学');
      expect(customPlanned.first.triggerAt, DateTime(2026, 9, 7, 7, 48));
    });
  });
}
