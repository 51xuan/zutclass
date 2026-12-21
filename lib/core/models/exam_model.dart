import 'dart:convert';

class ExamItem {
  const ExamItem({
    required this.id,
    required this.courseName,
    required this.timeText,
    required this.room,
    this.seatNo = '',
    this.campusName = '',
    this.examType = '期末考试',
    this.startDate,
  });

  final String id;
  final String courseName;
  final String timeText; // e.g. 2027-01-08 09:00-11:00
  final String room;
  final String seatNo;
  final String campusName;
  final String examType;
  final DateTime? startDate;

  int? daysUntil(DateTime now) {
    final d = startDate;
    if (d == null) return null;
    final from = DateTime.utc(now.year, now.month, now.day);
    final to = DateTime.utc(d.year, d.month, d.day);
    return to.difference(from).inDays;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'courseName': courseName,
    'timeText': timeText,
    'room': room,
    'seatNo': seatNo,
    'campusName': campusName,
    'examType': examType,
    'startDate': startDate?.toIso8601String(),
  };

  factory ExamItem.fromJson(Map<String, dynamic> json) => ExamItem(
    id: '${json['id'] ?? ''}',
    courseName: '${json['courseName'] ?? ''}',
    timeText: '${json['timeText'] ?? ''}',
    room: '${json['room'] ?? ''}',
    seatNo: '${json['seatNo'] ?? ''}',
    campusName: '${json['campusName'] ?? ''}',
    examType: '${json['examType'] ?? '期末考试'}',
    startDate: json['startDate'] != null
        ? DateTime.tryParse('${json['startDate']}')
        : null,
  );
}

class ExamParser {
  const ExamParser._();

  static DateTime? extractDate(String raw) {
    final m = RegExp(r'(20\d{2})[-/.年](\d{1,2})[-/.月](\d{1,2})').firstMatch(
      raw,
    );
    if (m == null) return null;
    return DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }

  static List<ExamItem> parseWiseduJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    List<dynamic> rows = const [];
    if (decoded is List) {
      rows = decoded;
    } else if (decoded is Map) {
      final datas = decoded['datas'];
      if (datas is Map) {
        for (final v in datas.values) {
          if (v is Map && v['rows'] is List) {
            rows = v['rows'] as List;
            break;
          }
        }
      }
      if (rows.isEmpty && decoded['rows'] is List) {
        rows = decoded['rows'] as List;
      }
    }

    final result = <ExamItem>[];
    var seq = 0;
    for (final item in rows) {
      if (item is! Map) continue;
      final row = Map<String, dynamic>.from(item);
      final name = _pick(row, ['KCM', 'KCMC', 'courseName']);
      if (name.isEmpty) continue;

      final kssj = _pick(row, ['KSSJ', 'KSSJMS', 'timeText']);
      final ksrq = _pick(row, ['KSRQ', 'date']);
      final timeText = kssj.isNotEmpty
          ? kssj
          : (ksrq.isNotEmpty ? ksrq : '时间待公布');
      final room = _pick(row, ['JASMC', 'KCDD', 'JXDD', 'room']);
      final seat = _pick(row, ['ZWH', 'KSZWH', 'seatNo']);
      final campus = _pick(row, ['XXXQDM_DISPLAY', 'XQMC', 'campusName']);
      final type = _pick(row, ['KSLXDM_DISPLAY', 'KSMC', 'examType']);

      result.add(
        ExamItem(
          id: 'ex_${seq++}_$name',
          courseName: name,
          timeText: timeText,
          room: room.isEmpty ? '考场待公布' : room,
          seatNo: seat,
          campusName: campus,
          examType: type.isEmpty ? '期末考试' : type,
          startDate: extractDate(timeText) ?? extractDate(ksrq),
        ),
      );
    }

    result.sort((a, b) {
      final ad = a.startDate ?? DateTime(2099);
      final bd = b.startDate ?? DateTime(2099);
      return ad.compareTo(bd);
    });
    return result;
  }

  static String _pick(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
        return '$v'.trim();
      }
    }
    return '';
  }
}
