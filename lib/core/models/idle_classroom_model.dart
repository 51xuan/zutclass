class IdleClassroomItem {
  const IdleClassroomItem({
    required this.name,
    required this.busySections,
  });

  final String name;

  /// Length-10 boolean mask for sections 1..10 (`true` = occupied, `false` = free).
  final List<bool> busySections;

  bool isFreeForRange(int startSection, int endSection) {
    for (var s = startSection; s <= endSection; s++) {
      final idx = s - 1;
      if (idx >= 0 && idx < busySections.length && busySections[idx]) {
        return false;
      }
    }
    return true;
  }

  int get freeSectionCount => busySections.where((b) => !b).length;

  Map<String, dynamic> toJson() => {
    'name': name,
    'busySections': busySections,
  };

  factory IdleClassroomItem.fromJson(Map<String, dynamic> json) {
    final raw = json['busySections'];
    final mask = <bool>[];
    if (raw is List) {
      for (final item in raw) {
        mask.add(item == true || item == 1 || '$item' == '1');
      }
    }
    while (mask.length < 10) {
      mask.add(false);
    }
    return IdleClassroomItem(
      name: '${json['name'] ?? ''}'.trim(),
      busySections: mask.take(10).toList(),
    );
  }
}

class IdleClassroomSnapshot {
  const IdleClassroomSnapshot({
    required this.buildingName,
    required this.dateText,
    required this.fetchedAt,
    required this.rooms,
  });

  final String buildingName;
  final String dateText;
  final DateTime fetchedAt;
  final List<IdleClassroomItem> rooms;

  List<IdleClassroomItem> freeRoomsForRange(int startSection, int endSection) =>
      rooms.where((r) => r.isFreeForRange(startSection, endSection)).toList();

  Map<String, dynamic> toJson() => {
    'buildingName': buildingName,
    'dateText': dateText,
    'fetchedAt': fetchedAt.toIso8601String(),
    'rooms': rooms.map((r) => r.toJson()).toList(),
  };

  factory IdleClassroomSnapshot.fromJson(Map<String, dynamic> json) {
    final raw = json['rooms'];
    final items = raw is List
        ? raw
              .whereType<Map>()
              .map(
                (e) => IdleClassroomItem.fromJson(Map<String, dynamic>.from(e)),
              )
              .where((r) => r.name.isNotEmpty)
              .toList()
        : <IdleClassroomItem>[];
    return IdleClassroomSnapshot(
      buildingName: '${json['buildingName'] ?? '教学楼'}',
      dateText: '${json['dateText'] ?? ''}',
      fetchedAt:
          DateTime.tryParse('${json['fetchedAt'] ?? ''}') ?? DateTime.now(),
      rooms: items,
    );
  }
}
