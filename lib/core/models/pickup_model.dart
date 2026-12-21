class PickupItem {
  const PickupItem({
    required this.id,
    required this.code,
    required this.station,
    this.courier = '',
    this.rawSms = '',
    required this.createdAt,
    this.pickedUp = false,
  });

  final String id;
  final String code;
  final String station;
  final String courier;
  final String rawSms;
  final DateTime createdAt;
  final bool pickedUp;

  PickupItem copyWith({
    String? code,
    String? station,
    String? courier,
    bool? pickedUp,
  }) {
    return PickupItem(
      id: id,
      code: code ?? this.code,
      station: station ?? this.station,
      courier: courier ?? this.courier,
      rawSms: rawSms,
      createdAt: createdAt,
      pickedUp: pickedUp ?? this.pickedUp,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'station': station,
    'courier': courier,
    'rawSms': rawSms,
    'createdAt': createdAt.toIso8601String(),
    'pickedUp': pickedUp,
  };

  factory PickupItem.fromJson(Map<String, dynamic> json) => PickupItem(
    id: '${json['id'] ?? ''}',
    code: '${json['code'] ?? ''}',
    station: '${json['station'] ?? '校园驿站'}',
    courier: '${json['courier'] ?? ''}',
    rawSms: '${json['rawSms'] ?? ''}',
    createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now(),
    pickedUp: json['pickedUp'] == true,
  );
}

class PickupSmsParser {
  const PickupSmsParser._();

  static const _couriers = [
    '顺丰',
    '京东',
    '中通',
    '圆通',
    '申通',
    '韵达',
    '极兔',
    '邮政',
    'EMS',
    '德邦',
    '菜鸟',
    '丰巢',
    '妈妈驿站',
    '兔喜',
  ];

  static PickupItem parse(String rawText) {
    final text = rawText.trim();
    var code = '';
    var station = '';
    var courier = '';

    // 1. Extract pickup code: prefer explicit label, then dash-separated shelf code
    final labeled = RegExp(
      r'(?:取件码|提货码|取货码|取件号|凭码|凭)\s*[：:为是]?\s*([A-Za-z0-9]{1,4}(?:-[A-Za-z0-9]{1,5}){1,3}|[A-Za-z0-9]{4,8})',
    ).firstMatch(text);
    if (labeled != null) {
      code = labeled.group(1)!.trim();
    } else {
      final shelf = RegExp(
        r'\b([A-Za-z]?\d{1,3}-\d{1,3}-\d{1,5}|[A-Za-z]\d{1,2}-\d{2,5})\b',
      ).firstMatch(text);
      if (shelf != null) {
        code = shelf.group(1)!;
      } else {
        final digits = RegExp(r'\b(\d{6,8})\b').firstMatch(text);
        if (digits != null) code = digits.group(1)!;
      }
    }

    // 2. Extract bracketed sender/station like 【菜鸟驿站】 or 【中原工学院南苑驿站】
    final bracket = RegExp(r'[【\[]([^】\]]{2,20})[】\]]').firstMatch(text);
    if (bracket != null) {
      station = bracket.group(1)!.trim();
    }
    final toStation = RegExp(
      r'(?:到达|已到|放至|存入)\s*([^\s，。,！!]{2,18}(?:驿站|快递柜|丰巢|代收点|快递点|菜鸟))',
    ).firstMatch(text);
    if (toStation != null) {
      station = toStation.group(1)!.trim();
    }

    // 3. Detect courier keyword
    for (final c in _couriers) {
      if (text.contains(c)) {
        courier = c;
        break;
      }
    }

    return PickupItem(
      id: 'pk_${DateTime.now().millisecondsSinceEpoch}',
      code: code.isEmpty ? text : code,
      station: station.isEmpty ? (courier.isEmpty ? '校园驿站' : '$courier驿站') : station,
      courier: courier,
      rawSms: text,
      createdAt: DateTime.now(),
    );
  }
}
