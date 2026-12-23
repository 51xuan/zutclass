import 'dart:math' as math;

/// Electricity meter type for 易校园 (`queryArea` / `queryBind` `type` param).
enum EcMeterType {
  lighting('照明 / 综合电', 1),
  airConditioner('空调 / 副表电', 2);

  const EcMeterType(this.label, this.typeCode);
  final String label;
  final int typeCode;

  static EcMeterType fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return EcMeterType.lighting;
  }
}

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
  static const String defaultProxyUrl =
      'https://zut-electricity-proxy.yousuobaobao.workers.dev';

  const ElectricityProfile({
    this.building = '北苑7号楼B照明',
    this.roomNo = 'B512',
    this.lowThresholdKwh = 15.0,
    this.channelName = '易校园 / 完美校园',
    this.ecProxyUrl = defaultProxyUrl,
    this.shiroJID = '',
    this.ecPlatform = 'DING_TALK_H5',
    this.meterType = EcMeterType.lighting,
    this.ecSchoolName = '',
    this.ecAreaId = '',
    this.ecAreaName = '',
    this.ecBuildingCode = '',
    this.ecBuildingName = '',
    this.ecFloorCode = '',
    this.ecFloorName = '',
    this.ecRoomCode = '',
    this.ecRoomName = '',
    this.apiEndpoint = '',
    this.authHeader = '',
    this.customPayload = '',
    this.readings = const [],
  });

  final String building;
  final String roomNo;
  final double lowThresholdKwh;
  final String channelName;

  // ECampus relay proxy (Plan 3: zero-capture shared ZUT electricity server)
  final String ecProxyUrl;

  // ECampus (application.xiaofubao.com/app/electric/*) native configuration
  final String shiroJID;
  final String ecPlatform;
  final EcMeterType meterType;
  final String ecSchoolName;
  final String ecAreaId;
  final String ecAreaName;
  final String ecBuildingCode;
  final String ecBuildingName;
  final String ecFloorCode;
  final String ecFloorName;
  final String ecRoomCode;
  final String ecRoomName;

  // Legacy / advanced custom HTTP endpoint fallback
  final String apiEndpoint;
  final String authHeader;
  final String customPayload;

  final List<ElectricityReading> readings;

  bool get hasEcProxy => ecProxyUrl.trim().isNotEmpty;

  bool get hasEcAuth => shiroJID.trim().isNotEmpty;

  bool get hasAutoElectricity => hasEcProxy || hasEcAuth || hasCustomEndpoint;

  bool get hasEcRoomCodes =>
      ecAreaId.trim().isNotEmpty &&
      ecBuildingCode.trim().isNotEmpty &&
      ecFloorCode.trim().isNotEmpty &&
      ecRoomCode.trim().isNotEmpty;

  bool get hasCustomEndpoint => apiEndpoint.trim().isNotEmpty;

  String get roomLabel {
    if (ecRoomName.trim().isNotEmpty) return ecRoomName.trim();
    return building.isEmpty ? roomNo : '$building · $roomNo';
  }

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
    String? ecProxyUrl,
    String? shiroJID,
    String? ecPlatform,
    EcMeterType? meterType,
    String? ecSchoolName,
    String? ecAreaId,
    String? ecAreaName,
    String? ecBuildingCode,
    String? ecBuildingName,
    String? ecFloorCode,
    String? ecFloorName,
    String? ecRoomCode,
    String? ecRoomName,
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
      ecProxyUrl: ecProxyUrl ?? this.ecProxyUrl,
      shiroJID: shiroJID ?? this.shiroJID,
      ecPlatform: ecPlatform ?? this.ecPlatform,
      meterType: meterType ?? this.meterType,
      ecSchoolName: ecSchoolName ?? this.ecSchoolName,
      ecAreaId: ecAreaId ?? this.ecAreaId,
      ecAreaName: ecAreaName ?? this.ecAreaName,
      ecBuildingCode: ecBuildingCode ?? this.ecBuildingCode,
      ecBuildingName: ecBuildingName ?? this.ecBuildingName,
      ecFloorCode: ecFloorCode ?? this.ecFloorCode,
      ecFloorName: ecFloorName ?? this.ecFloorName,
      ecRoomCode: ecRoomCode ?? this.ecRoomCode,
      ecRoomName: ecRoomName ?? this.ecRoomName,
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
    'ecProxyUrl': ecProxyUrl,
    'shiroJID': shiroJID,
    'ecPlatform': ecPlatform,
    'meterType': meterType.name,
    'ecSchoolName': ecSchoolName,
    'ecAreaId': ecAreaId,
    'ecAreaName': ecAreaName,
    'ecBuildingCode': ecBuildingCode,
    'ecBuildingName': ecBuildingName,
    'ecFloorCode': ecFloorCode,
    'ecFloorName': ecFloorName,
    'ecRoomCode': ecRoomCode,
    'ecRoomName': ecRoomName,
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
      ecProxyUrl: '${json['ecProxyUrl'] ?? defaultProxyUrl}',
      shiroJID: '${json['shiroJID'] ?? ''}',
      ecPlatform: '${json['ecPlatform'] ?? 'DING_TALK_H5'}',
      meterType: EcMeterType.fromName(json['meterType'] as String?),
      ecSchoolName: '${json['ecSchoolName'] ?? ''}',
      ecAreaId: '${json['ecAreaId'] ?? ''}',
      ecAreaName: '${json['ecAreaName'] ?? ''}',
      ecBuildingCode: '${json['ecBuildingCode'] ?? ''}',
      ecBuildingName: '${json['ecBuildingName'] ?? ''}',
      ecFloorCode: '${json['ecFloorCode'] ?? ''}',
      ecFloorName: '${json['ecFloorName'] ?? ''}',
      ecRoomCode: '${json['ecRoomCode'] ?? ''}',
      ecRoomName: '${json['ecRoomName'] ?? ''}',
      apiEndpoint: '${json['apiEndpoint'] ?? ''}',
      authHeader: '${json['authHeader'] ?? ''}',
      customPayload: '${json['customPayload'] ?? ''}',
      readings: items,
    );
  }
}
