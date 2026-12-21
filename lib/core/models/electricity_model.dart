import 'dart:math' as math;

class ElectricityReading {
  const ElectricityReading({
    required this.kwh,
    required this.recordedAt,
    this.source = '手动记录',
    this.isRecharge = false,
  });

  final double kwh;
  final DateTime recordedAt;
  final String source;
  final bool isRecharge;

  Map<String, dynamic> toJson() => {
    'kwh': kwh,
    'recordedAt': recordedAt.toIso8601String(),
    'source': source,
    'isRecharge': isRecharge,
  };

  factory ElectricityReading.fromJson(Map<String, dynamic> json) =>
      ElectricityReading(
        kwh: (json['kwh'] as num).toDouble(),
        recordedAt: DateTime.parse('${json['recordedAt']}'),
        source: '${json['source'] ?? '手动记录'}',
        isRecharge: json['isRecharge'] == true,
      );
}

class ElectricityProfile {
  const ElectricityProfile({
    this.building = '南苑10号楼',
    this.roomNo = '512',
    this.lowThresholdKwh = 15.0,
    this.channelName = '易校园 / 完美校园',
    this.apiEndpoint = '',
    this.authHeader = '',
    this.customPayload = '',
    this.readings = const [],
  });

  final String building;
  final String roomNo;
  final double lowThresholdKwh;
  final String channelName;
  final String apiEndpoint;
  final String authHeader;
  final String customPayload;
  final List<ElectricityReading> readings;

  String get roomLabel =>
      building.isEmpty ? roomNo : '$building · $roomNo';

  ElectricityReading? get latest => readings.isEmpty ? null : sortedReadings.last;

  List<ElectricityReading> get sortedReadings {
    final copy = List<ElectricityReading>.from(readings);
    copy.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return copy;
  }

  bool get isLow {
    final cur = latest;
    return cur != null && cur.kwh <= lowThresholdKwh;
  }

  /// Calculates average daily consumption (kWh/day) over [days] window,
  /// skipping upward jumps caused by electricity recharges.
  double? averageDailyUsage({int days = 7, DateTime? now}) {
    final list = sortedReadings;
    if (list.length < 2) return null;
    final cutoff = (now ?? DateTime.now()).subtract(Duration(days: days));
    final window = list.where((r) => !r.recordedAt.isBefore(cutoff)).toList();
    final source = window.length >= 2 ? window : list;

    var consumedKwh = 0.0;
    var elapsedDays = 0.0;
    for (var i = 1; i < source.length; i++) {
      final prev = source[i - 1];
      final curr = source[i];
      final diffHours =
          curr.recordedAt.difference(prev.recordedAt).inMinutes / 60.0;
      if (diffHours <= 0.5) continue;
      final delta = prev.kwh - curr.kwh;
      if (delta > 0 && !curr.isRecharge) {
        consumedKwh += delta;
        elapsedDays += diffHours / 24.0;
      }
    }
    if (elapsedDays <= 0.05 || consumedKwh <= 0) return null;
    return consumedKwh / elapsedDays;
  }

  double? estimatedDaysLeft({DateTime? now}) {
    final cur = latest;
    if (cur == null) return null;
    final daily =
        averageDailyUsage(days: 7, now: now) ??
        averageDailyUsage(days: 30, now: now);
    if (daily == null || daily <= 0.01) return null;
    return math.max(0, cur.kwh / daily);
  }

  List<ElectricityReading> readingsInWindow(int days, {DateTime? now}) {
    final cutoff = (now ?? DateTime.now()).subtract(Duration(days: days));
    final list = sortedReadings
        .where((r) => !r.recordedAt.isBefore(cutoff))
        .toList();
    return list.isEmpty ? sortedReadings : list;
  }

  ElectricityProfile copyWith({
    String? building,
    String? roomNo,
    double? lowThresholdKwh,
    String? channelName,
    String? apiEndpoint,
    String? authHeader,
    String? customPayload,
    List<ElectricityReading>? readings,
  }) {
    return ElectricityProfile(
      building: building ?? this.building,
      roomNo: roomNo ?? this.roomNo,
      lowThresholdKwh: lowThresholdKwh ?? this.lowThresholdKwh,
      channelName: channelName ?? this.channelName,
      apiEndpoint: apiEndpoint ?? this.apiEndpoint,
      authHeader: authHeader ?? this.authHeader,
      customPayload: customPayload ?? this.customPayload,
      readings: readings ?? this.readings,
    );
  }

  Map<String, dynamic> toJson() => {
    'building': building,
    'roomNo': roomNo,
    'lowThresholdKwh': lowThresholdKwh,
    'channelName': channelName,
    'apiEndpoint': apiEndpoint,
    'authHeader': authHeader,
    'customPayload': customPayload,
    'readings': readings.map((e) => e.toJson()).toList(),
  };

  factory ElectricityProfile.fromJson(Map<String, dynamic> json) {
    final raw = json['readings'];
    final items = raw is List
        ? raw
              .whereType<Map>()
              .map(
                (e) => ElectricityReading.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : <ElectricityReading>[];
    return ElectricityProfile(
      building: '${json['building'] ?? '南苑10号楼'}',
      roomNo: '${json['roomNo'] ?? '512'}',
      lowThresholdKwh: (json['lowThresholdKwh'] as num?)?.toDouble() ?? 15.0,
      channelName: '${json['channelName'] ?? '易校园 / 完美校园'}',
      apiEndpoint: '${json['apiEndpoint'] ?? ''}',
      authHeader: '${json['authHeader'] ?? ''}',
      customPayload: '${json['customPayload'] ?? ''}',
      readings: items,
    );
  }
}
