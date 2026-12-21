import '../core/models/course.dart';

enum PlaceCategory { teaching, dorm, dining, library, sports, gate }

class ZutLandmark {
  const ZutLandmark({
    required this.name,
    required this.campus,
    required this.category,
    required this.x,
    required this.y,
    required this.description,
    this.aliases = const [],
  });

  final String name;
  final ZutCampus campus;
  final PlaceCategory category;
  final double x; // Normalized 0..1 on schematic map
  final double y;
  final String description;
  final List<String> aliases;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q) ||
        aliases.any((a) => a.toLowerCase().contains(q));
  }
}

class CampusShuttleTip {
  const CampusShuttleTip({
    required this.route,
    required this.subtitle,
    required this.details,
  });

  final String route;
  final String subtitle;
  final String details;
}

class ZutCampusDirectory {
  const ZutCampusDirectory._();

  static const List<ZutLandmark> landmarks = [
    // 龙湖校区主要建筑
    ZutLandmark(
      name: '龙湖图书馆',
      campus: ZutCampus.longhu,
      category: PlaceCategory.library,
      x: 0.50,
      y: 0.36,
      description: '龙湖校区核心地标，一楼大厅设自助打印与自习区',
      aliases: ['图书馆', '主图', '自习'],
    ),
    ZutLandmark(
      name: '2号教学组团',
      campus: ZutCampus.longhu,
      category: PlaceCategory.teaching,
      x: 0.30,
      y: 0.48,
      description: '公共课与专业课集中教学楼，含演播大厅',
      aliases: ['2号组团', '二号组团', '2教', '二组团'],
    ),
    ZutLandmark(
      name: '3号教学组团',
      campus: ZutCampus.longhu,
      category: PlaceCategory.teaching,
      x: 0.70,
      y: 0.46,
      description: '高层多媒体教学组团，配电梯，西门一楼有自助打印机',
      aliases: ['3号组团', '三号组团', '3教', '三组团'],
    ),
    ZutLandmark(
      name: '4号教学楼',
      campus: ZutCampus.longhu,
      category: PlaceCategory.teaching,
      x: 0.56,
      y: 0.62,
      description: '基础教学与实验实训楼',
      aliases: ['4教', '四号教学楼', '四教'],
    ),
    ZutLandmark(
      name: '南苑学生公寓',
      campus: ZutCampus.longhu,
      category: PlaceCategory.dorm,
      x: 0.28,
      y: 0.78,
      description: '南苑宿舍楼群（含5号/10号/11号楼等），近南苑餐厅',
      aliases: ['南苑', '宿舍', '公寓', '南苑10号楼', '南苑5号楼'],
    ),
    ZutLandmark(
      name: '南苑餐厅',
      campus: ZutCampus.longhu,
      category: PlaceCategory.dining,
      x: 0.44,
      y: 0.80,
      description: '一层二层风味丰富，三层设民族餐厅',
      aliases: ['南餐', '一餐', '食堂'],
    ),
    ZutLandmark(
      name: '北苑餐厅',
      campus: ZutCampus.longhu,
      category: PlaceCategory.dining,
      x: 0.72,
      y: 0.22,
      description: '三层配电梯，近北侧生活区与运动场',
      aliases: ['北餐', '食堂'],
    ),
    ZutLandmark(
      name: '新苑 / 味苑餐厅',
      campus: ZutCampus.longhu,
      category: PlaceCategory.dining,
      x: 0.20,
      y: 0.28,
      description: '含特色小吃窗口与卡座就餐区',
      aliases: ['新苑', '味苑', '食堂'],
    ),
    ZutLandmark(
      name: '田径场与体育馆',
      campus: ZutCampus.longhu,
      category: PlaceCategory.sports,
      x: 0.82,
      y: 0.68,
      description: '体育课、体测与晚间夜跑区域',
      aliases: ['操场', '体育场', '体育馆'],
    ),
    ZutLandmark(
      name: '龙湖校区南门',
      campus: ZutCampus.longhu,
      category: PlaceCategory.gate,
      x: 0.50,
      y: 0.92,
      description: '淮河路1号主校门，近公交及地铁接驳点',
      aliases: ['南门', '大门', '淮河路'],
    ),
    // 中原校区主要建筑
    ZutLandmark(
      name: '中原校区图书馆',
      campus: ZutCampus.zhongyuan,
      category: PlaceCategory.library,
      x: 0.48,
      y: 0.40,
      description: '中原中路41号老校区图书馆与阅览室',
      aliases: ['图书馆', '中原图'],
    ),
    ZutLandmark(
      name: '基础实验与主教学楼',
      campus: ZutCampus.zhongyuan,
      category: PlaceCategory.teaching,
      x: 0.34,
      y: 0.56,
      description: '中原校区核心教学与实验用房',
      aliases: ['教学楼', '实验楼'],
    ),
    ZutLandmark(
      name: '中原校区学生食堂',
      campus: ZutCampus.zhongyuan,
      category: PlaceCategory.dining,
      x: 0.68,
      y: 0.54,
      description: '学生日常就餐中心',
      aliases: ['食堂', '餐厅'],
    ),
    ZutLandmark(
      name: '中原校区北门',
      campus: ZutCampus.zhongyuan,
      category: PlaceCategory.gate,
      x: 0.50,
      y: 0.16,
      description: '中原中路41号主入口，近地铁1号线绿城广场/碧沙岗方向',
      aliases: ['大门', '中原中路'],
    ),
  ];

  static const List<CampusShuttleTip> commuteTips = [
    CampusShuttleTip(
      route: '校际通勤班车（龙湖 ↔ 中原 / 航空港）',
      subtitle: '具体发车时刻以学校「网上办事服务大厅」后勤通知为准',
      details: '建议在「i.zut.edu.cn」或学校企业微信工作台查看最新学期班车表，节假日及寒暑假运行频次会有调整。',
    ),
    CampusShuttleTip(
      route: '龙湖校区 → 郑州市区（地铁城郊线）',
      subtitle: '双湖大道站 / 华南城西站接驳',
      details: '从龙湖校区南门出校后可乘公交或共享电单车前往地铁城郊线（2号线南延）双湖大道站，换乘直达市中心与郑州东站。',
    ),
    CampusShuttleTip(
      route: '中原校区 → 市内交通',
      subtitle: '中原中路41号 · 地铁/BRT直达',
      details: '周边公交密集，近地铁1号线、5号线、10号线换乘枢纽，前往二七广场、郑州站均十分便捷。',
    ),
  ];

  static const List<String> commonBuildingsLonghu = [
    '全部楼栋',
    '2号教学组团',
    '3号教学组团',
    '4号教学楼',
    '实验楼',
  ];

  static const List<String> commonRoomsSample = [
    '2号教学组团 201',
    '2号教学组团 205',
    '2号教学组团 308',
    '3号教学组团 104',
    '3号教学组团 302',
    '3号教学组团 412',
    '3号教学组团 506',
    '4号教学楼 102',
    '4号教学楼 210',
    '4号教学楼 305',
    '实验楼 203',
  ];
}
