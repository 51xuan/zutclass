import 'dart:convert';

import '../core/models/course.dart';
import '../core/models/zut_calendar.dart';

class ZutJwParser {
  const ZutJwParser._();

  /// Parses Wisedu (金智 Ehall) `jw.zut.edu.cn/jwapp/sys/wdkb` JSON payloads.
  /// Supports `datas.xskcb.rows`, `datas.cxxszhxqkb.rows`, or a raw JSON list.
  static List<Course> parseWiseduJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    List<dynamic> rows = const [];

    if (decoded is List) {
      rows = decoded;
    } else if (decoded is Map) {
      final datas = decoded['datas'];
      if (datas is Map) {
        for (final key in const ['xskcb', 'cxxszhxqkb', 'xskcb_list']) {
          final section = datas[key];
          if (section is Map && section['rows'] is List) {
            rows = section['rows'] as List;
            break;
          }
        }
      }
      if (rows.isEmpty && decoded['rows'] is List) {
        rows = decoded['rows'] as List;
      }
    }

    final colorMap = <String, int>{};
    final result = <Course>[];
    var seq = 0;

    for (final item in rows) {
      if (item is! Map) continue;
      final row = Map<String, dynamic>.from(item);

      final name = _pickText(row, [
        'KCM',
        'KCMC',
        'SYXMMC',
        'kcm',
        'name',
        'courseName',
      ]);
      if (name.isEmpty) continue;

      final teacher = _pickText(row, ['SKJS', 'JSXM', 'skjs', 'teacher', 'JSM']);
      final room = _pickText(row, [
        'JASMC',
        'SKDD',
        'JXDD',
        'SYSMC',
        'jasmc',
        'room',
        'location',
      ]);
      final day = _pickInt(row, ['SKXQ', 'XQ', 'skxq', 'dayOfWeek', 'day'], fallback: 1);
      final start = _pickInt(
        row,
        ['KSJC', 'KSJCDM', 'ksjc', 'startSection', 'start'],
        fallback: 1,
      );
      final end = _pickInt(
        row,
        ['JSJC', 'JSJCDM', 'jsjc', 'endSection', 'end'],
        fallback: start + 1,
      );
      final credit = double.tryParse(_pickText(row, ['XF', 'xf', 'credit'])) ?? 0;

      final skzc = _pickText(row, ['SKZC', 'skzc']);
      final zcmc = _pickText(row, ['ZCMC', 'SKZCMC', 'zcmc', 'weeksText']);
      var weeks = parseWeeksBitmask(skzc);
      if (weeks.isEmpty) {
        weeks = parseWeeksExpression(zcmc);
      }
      if (weeks.isEmpty) {
        weeks = List<int>.generate(16, (i) => i + 1);
      }

      final colorIndex = colorMap.putIfAbsent(name, () => colorMap.length % 8);
      result.add(
        Course(
          id: 'jw_${seq++}_${day}_${start}_$end',
          name: name,
          teacher: teacher,
          room: room,
          dayOfWeek: day.clamp(1, 7),
          startSection: start.clamp(1, 10),
          endSection: end.clamp(start.clamp(1, 10), 10),
          weeks: weeks,
          colorIndex: colorIndex,
          credit: credit,
        ),
      );
    }

    return result;
  }

  /// Parses Wisedu binary string e.g. `"1111111100000000"` -> `[1..8]`.
  static List<int> parseWeeksBitmask(String bitmask) {
    final trimmed = bitmask.trim();
    if (trimmed.isEmpty || !RegExp(r'^[01]+$').hasMatch(trimmed)) {
      return const [];
    }
    final weeks = <int>[];
    for (var i = 0; i < trimmed.length; i++) {
      if (trimmed[i] == '1') {
        weeks.add(i + 1);
      }
    }
    return weeks;
  }

  /// Parses Chinese week strings like `"1-16周"`, `"1-15周(单)"`, `"2-16双周"`, `"1-8,10-16周"`.
  static List<int> parseWeeksExpression(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return const [];
    final weeks = <int>{};
    final parts = cleaned.split(RegExp(r'[,，、;；\s]+'));
    for (final part in parts) {
      if (part.isEmpty) continue;
      final oddOnly = part.contains('单');
      final evenOnly = part.contains('双');
      final rangeMatch = RegExp(r'(\d+)\s*[-~至到]\s*(\d+)').firstMatch(part);
      if (rangeMatch != null) {
        final a = int.parse(rangeMatch.group(1)!);
        final b = int.parse(rangeMatch.group(2)!);
        for (var w = a; w <= b; w++) {
          if (oddOnly && w.isEven) continue;
          if (evenOnly && w.isOdd) continue;
          weeks.add(w);
        }
      } else {
        final single = RegExp(r'(\d+)').firstMatch(part);
        if (single != null) {
          weeks.add(int.parse(single.group(1)!));
        }
      }
    }
    final list = weeks.toList()..sort();
    return list;
  }

  /// Parses WakeUp CSV (`课程名称,星期,开始节数,结束节数,老师,地点,周数`).
  static List<Course> parseWakeUpCsv(String csv) {
    final lines = const LineSplitter().convert(csv);
    final result = <Course>[];
    final colorMap = <String, int>{};
    var seq = 0;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('课程名称') || line.startsWith('name')) {
        continue;
      }
      final cols = _splitCsvLine(line);
      if (cols.length < 4) continue;

      final name = cols[0].trim();
      if (name.isEmpty) continue;
      final day = int.tryParse(cols[1].trim()) ?? 1;
      final start = int.tryParse(cols[2].trim()) ?? 1;
      final end = int.tryParse(cols[3].trim()) ?? start + 1;
      final teacher = cols.length > 4 ? cols[4].trim() : '';
      final room = cols.length > 5 ? cols[5].trim() : '';
      final weeksRaw = cols.length > 6 ? cols[6].trim() : '1-16周';
      final weeks = parseWeeksExpression(weeksRaw);

      final colorIndex = colorMap.putIfAbsent(name, () => colorMap.length % 8);
      result.add(
        Course(
          id: 'csv_${seq++}',
          name: name,
          teacher: teacher,
          room: room,
          dayOfWeek: day.clamp(1, 7),
          startSection: start.clamp(1, 10),
          endSection: end.clamp(start.clamp(1, 10), 10),
          weeks: weeks.isEmpty ? List<int>.generate(16, (i) => i + 1) : weeks,
          colorIndex: colorIndex,
        ),
      );
    }
    return result;
  }

  /// Exports the semester timetable into standard RFC 5545 iCalendar (.ics).
  static String exportIcs({
    required List<Course> courses,
    required List<BellSlot> bells,
    required DateTime semesterStart,
    required String calendarName,
  }) {
    final buf = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//ZUTClass//Zhongyuan University of Technology//CN')
      ..writeln('X-WR-CALNAME:$calendarName')
      ..writeln('X-WR-TIMEZONE:Asia/Shanghai');

    var uidSeq = 1;
    for (final course in courses) {
      if (course.cancelled) continue;
      final (startMin, endMin) = course.minuteBoundsFor(bells);
      final targetWeeks = course.weeks.isEmpty
          ? List<int>.generate(16, (i) => i + 1)
          : course.weeks;

      for (final week in targetWeeks) {
        final dayDate = ZutAcademicCalendar.dateForWeekDay(
          semesterStart,
          week,
          course.dayOfWeek,
        );
        final dtStart = DateTime(
          dayDate.year,
          dayDate.month,
          dayDate.day,
          startMin ~/ 60,
          startMin % 60,
        );
        final dtEnd = DateTime(
          dayDate.year,
          dayDate.month,
          dayDate.day,
          endMin ~/ 60,
          endMin % 60,
        );
        buf
          ..writeln('BEGIN:VEVENT')
          ..writeln('UID:zutclass-${uidSeq++}@zut.edu.cn')
          ..writeln('DTSTART;TZID=Asia/Shanghai:${_icsStamp(dtStart)}')
          ..writeln('DTEND;TZID=Asia/Shanghai:${_icsStamp(dtEnd)}')
          ..writeln('SUMMARY:${_escapeIcs(course.name)}')
          ..writeln('LOCATION:${_escapeIcs(course.room)}')
          ..writeln(
            'DESCRIPTION:${_escapeIcs("教师: ${course.teacher} | 第$week周 ${course.startSection}-${course.endSection}节")}',
          )
          ..writeln('END:VEVENT');
      }
    }

    buf.writeln('END:VCALENDAR');
    return buf.toString();
  }

  static String _icsStamp(DateTime d) {
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${d.year}${pad(d.month)}${pad(d.day)}T${pad(d.hour)}${pad(d.minute)}00';
  }

  static String _escapeIcs(String s) => s
      .replaceAll('\\', '\\\\')
      .replaceAll('\n', '\\n')
      .replaceAll(',', '\\,')
      .replaceAll(';', '\\;');

  static List<String> _splitCsvLine(String line) {
    final result = <String>[];
    final current = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ',' && !inQuotes) {
        result.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    result.add(current.toString());
    return result;
  }

  static String _pickText(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
        return '$v'.trim();
      }
    }
    return '';
  }

  static int _pickInt(
    Map<String, dynamic> map,
    List<String> keys, {
    required int fallback,
  }) {
    for (final k in keys) {
      final v = map[k];
      if (v is num) return v.toInt();
      if (v != null) {
        final parsed = int.tryParse('$v'.trim());
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }
}
