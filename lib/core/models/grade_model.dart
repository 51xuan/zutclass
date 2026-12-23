import 'dart:convert';

class GradeRecord {
  const GradeRecord({
    required this.id,
    required this.courseName,
    required this.term,
    required this.credit,
    required this.scoreText,
    required this.scoreNum,
    required this.gpa,
    this.courseType = '',
  });

  final String id;
  final String courseName;
  final String term; // e.g. 2025-2026-2
  final double credit;
  final String scoreText;
  final double? scoreNum;
  final double gpa;
  final String courseType;

  bool get passed => gpa > 0 || (scoreNum != null && scoreNum! >= 60);

  Map<String, dynamic> toJson() => {
    'id': id,
    'courseName': courseName,
    'term': term,
    'credit': credit,
    'scoreText': scoreText,
    'scoreNum': scoreNum,
    'gpa': gpa,
    'courseType': courseType,
  };

  factory GradeRecord.fromJson(Map<String, dynamic> json) => GradeRecord(
    id: '${json['id'] ?? ''}',
    courseName: '${json['courseName'] ?? ''}',
    term: '${json['term'] ?? ''}',
    credit: (json['credit'] as num?)?.toDouble() ?? 0,
    scoreText: '${json['scoreText'] ?? ''}',
    scoreNum: (json['scoreNum'] as num?)?.toDouble(),
    gpa: (json['gpa'] as num?)?.toDouble() ?? 0,
    courseType: '${json['courseType'] ?? ''}',
  );
}

class TermGpaPoint {
  const TermGpaPoint({
    required this.term,
    required this.gpa,
    required this.credits,
    required this.count,
  });

  final String term;
  final double gpa;
  final double credits;
  final int count;
}

class GpaSummary {
  const GpaSummary({
    required this.weightedGpa,
    required this.weightedScore,
    required this.totalCredits,
    required this.passedCount,
    required this.failedCount,
    required this.byTerm,
  });

  final double weightedGpa;
  final double weightedScore;
  final double totalCredits;
  final int passedCount;
  final int failedCount;
  final List<TermGpaPoint> byTerm;

  /// What-if simulator: calculates projected overall GPA if the student adds
  /// [addedCredits] at [targetGpa].
  double simulate({required double addedCredits, required double targetGpa}) {
    final nextCredits = totalCredits + addedCredits;
    if (nextCredits <= 0) return 0;
    return ((weightedGpa * totalCredits) + (targetGpa * addedCredits)) /
        nextCredits;
  }

  static GpaSummary compute(List<GradeRecord> records) {
    if (records.isEmpty) {
      return const GpaSummary(
        weightedGpa: 0,
        weightedScore: 0,
        totalCredits: 0,
        passedCount: 0,
        failedCount: 0,
        byTerm: [],
      );
    }

    var creditSum = 0.0;
    var gpaWeighted = 0.0;
    var scoreCreditSum = 0.0;
    var scoreWeighted = 0.0;
    var passed = 0;
    var failed = 0;

    final grouped = <String, List<GradeRecord>>{};
    for (final r in records) {
      if (r.passed) {
        passed++;
      } else {
        failed++;
      }
      if (r.credit > 0) {
        creditSum += r.credit;
        gpaWeighted += r.gpa * r.credit;
        if (r.scoreNum != null) {
          scoreCreditSum += r.credit;
          scoreWeighted += r.scoreNum! * r.credit;
        }
      }
      final key = r.term.isEmpty ? '其他学期' : r.term;
      (grouped[key] ??= []).add(r);
    }

    final terms = grouped.keys.toList()..sort();
    final byTerm = <TermGpaPoint>[];
    for (final t in terms) {
      final list = grouped[t]!;
      var tc = 0.0;
      var tg = 0.0;
      for (final r in list) {
        if (r.credit > 0) {
          tc += r.credit;
          tg += r.gpa * r.credit;
        }
      }
      byTerm.add(
        TermGpaPoint(
          term: t,
          gpa: tc > 0 ? tg / tc : 0,
          credits: tc,
          count: list.length,
        ),
      );
    }

    return GpaSummary(
      weightedGpa: creditSum > 0 ? gpaWeighted / creditSum : 0,
      weightedScore: scoreCreditSum > 0 ? scoreWeighted / scoreCreditSum : 0,
      totalCredits: creditSum,
      passedCount: passed,
      failedCount: failed,
      byTerm: byTerm,
    );
  }
}

class GradeParser {
  const GradeParser._();

  /// Converts numeric or Chinese-level score into a standard 5.0-scale GPA
  /// (`(score - 50) / 10` for >= 60, common in Chinese engineering universities).
  static double scoreToGpa(String scoreText, double? scoreNum) {
    if (scoreNum != null) {
      if (scoreNum < 60) return 0;
      return ((scoreNum - 50) / 10.0).clamp(1.0, 5.0);
    }
    final t = scoreText.trim();
    if (t.contains('优')) return 4.5;
    if (t.contains('良')) return 3.5;
    if (t.contains('中')) return 2.5;
    if (t.contains('及格') || t.contains('合格') || t.contains('通过')) return 1.5;
    return 0;
  }

  static double? parseScoreNum(String scoreText) {
    final direct = double.tryParse(scoreText.trim());
    if (direct != null) return direct;
    final t = scoreText.trim();
    if (t.contains('优')) return 95;
    if (t.contains('良')) return 85;
    if (t.contains('中')) return 75;
    if (t.contains('及格') || t.contains('合格') || t.contains('通过')) return 65;
    if (t.contains('不及格') || t.contains('不合格')) return 50;
    return null;
  }

  static List<GradeRecord> parseWiseduJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    List<dynamic> rows = const [];
    if (decoded is List) {
      rows = decoded;
    } else if (decoded is Map) {
      final datas = decoded['datas'];
      if (datas is Map) {
        for (final value in datas.values) {
          if (value is Map && value['rows'] is List) {
            rows = value['rows'] as List;
            break;
          }
        }
      }
      if (rows.isEmpty && decoded['rows'] is List) {
        rows = decoded['rows'] as List;
      }
    }

    final result = <GradeRecord>[];
    var seq = 0;
    for (final item in rows) {
      if (item is! Map) continue;
      final row = Map<String, dynamic>.from(item);
      final name = _pick(row, ['KCM', 'KCMC', 'courseName', 'kcm']);
      if (name.isEmpty) continue;
      final term = _pick(row, ['XNXQDM', 'XNXQDM_DISPLAY', 'term']);
      final credit = double.tryParse(_pick(row, ['XF', 'credit'])) ?? 0;
      final scoreText = _pick(row, ['XSZCJMC', 'ZCJ', 'DJCJMC', 'score']);
      final scoreNum = parseScoreNum(scoreText);
      final rawGpa = double.tryParse(_pick(row, ['XFJD', 'JD', 'gpa']));
      // Some Wisedu deployments store (credit * gpa) in XFJD instead of 0-5.0 GPA.
      final normalizedRawGpa = (rawGpa != null && credit > 0 && rawGpa > 5.05)
          ? (rawGpa / credit).clamp(0.0, 5.0)
          : rawGpa;
      final gpa = normalizedRawGpa ?? scoreToGpa(scoreText, scoreNum);
      final type = _pick(row, [
        'KCXZDM_DISPLAY',
        'KCLBDM_DISPLAY',
        'courseType',
      ]);

      result.add(
        GradeRecord(
          id: 'g_${seq++}_${term}_$name',
          courseName: name,
          term: term,
          credit: credit,
          scoreText: scoreText.isEmpty ? '--' : scoreText,
          scoreNum: scoreNum,
          gpa: gpa,
          courseType: type,
        ),
      );
    }
    return deduplicateAndSort(result);
  }

  /// Deduplicates records by `(term, courseName, scoreText)` and sorts newest
  /// semester first.
  static List<GradeRecord> deduplicateAndSort(List<GradeRecord> records) {
    final seen = <String, GradeRecord>{};
    for (final r in records) {
      final key = '${r.term.trim()}|${r.courseName.trim()}|${r.scoreText.trim()}';
      seen[key] = r;
    }
    final list = seen.values.toList();
    list.sort((a, b) {
      final termCmp = b.term.compareTo(a.term);
      if (termCmp != 0) return termCmp;
      return a.courseName.compareTo(b.courseName);
    });
    return list;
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
