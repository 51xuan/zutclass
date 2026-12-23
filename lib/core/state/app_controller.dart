import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/zut_electricity_service.dart';
import '../../data/zut_weather_service.dart';
import '../../theme/app_theme.dart';
import '../models/course.dart';
import '../models/electricity_model.dart';
import '../models/exam_model.dart';
import '../models/friend_schedule.dart';
import '../models/grade_model.dart';
import '../models/idle_classroom_model.dart';
import '../models/pickup_model.dart';
import '../models/schedule_adjustment.dart';
import '../models/semester_stats.dart';
import '../models/task_model.dart';
import '../models/zut_calendar.dart';
import '../services/class_reminder_service.dart';
import '../widgets/widget_bridge.dart';

class AppController extends ChangeNotifier {
  AppController();

  static const _kCampus = 'zut_campus';
  static const _kPalette = 'zut_palette';
  static const _kBackdropPreset = 'zut_backdrop_preset';
  static const _kThemeMode = 'zut_theme_mode';
  static const _kSemesterStart = 'zut_semester_start';
  static const _kBells = 'zut_bells';
  static const _kCourses = 'zut_courses';
  static const _kElectricity = 'zut_electricity';
  static const _kTasks = 'zut_tasks';
  static const _kFriends = 'zut_friends';
  static const _kCustomEvents = 'zut_custom_events';
  static const _kGrades = 'zut_grades';
  static const _kExams = 'zut_exams';
  static const _kAdjustments = 'zut_adjustments';
  static const _kPickups = 'zut_pickups';
  static const _kArchives = 'zut_archives';
  static const _kIdleClassrooms = 'zut_idle_classrooms';
  static const _kWallpaperPath = 'zut_wallpaper_path';
  static const _kWallpaperOpacity = 'zut_wallpaper_opacity';
  static const _kWallpaperBlur = 'zut_wallpaper_blur';
  static const _kGridRowHeight = 'zut_grid_row_height';
  static const _kGridCardRadius = 'zut_grid_card_radius';
  static const _kGridCardOpacity = 'zut_grid_card_opacity';
  static const _kShowNonCurrentWeek = 'zut_show_non_current_week';
  static const _kShowWeekend = 'zut_show_weekend';
  static const _kGlassEffect = 'zut_glass_effect';
  static const _kHomeOrder = 'zut_home_order';
  static const _kShowCat = 'zut_show_cat';
  static const _kCatPets = 'zut_cat_pets';
  static const _kUserNick = 'zut_user_nick';
  static const _kReminderEnabled = 'zut_reminder_enabled';
  static const _kReminderLeadMinutes = 'zut_reminder_lead_minutes';
  static const _kHasSeeded = 'zut_has_seeded_v1';
  static const _kAppliedLiquidGlassV3 = 'zut_applied_liquid_glass_v3';

  SharedPreferences? _prefs;
  bool _ready = false;
  bool get ready => _ready;

  ZutCampus _campus = ZutCampus.longhu;
  ZutCampus get campus => _campus;

  ZutPalette _palette = ZutPalette.obsidianEmerald;
  ZutPalette get palette => _palette;

  ZutBackdropPreset _backdropPreset = ZutBackdropPreset.obsidianMatrix;
  ZutBackdropPreset get backdropPreset => _backdropPreset;

  ThemeMode _themeMode = ThemeMode.dark;
  ThemeMode get themeMode => _themeMode;

  DateTime _semesterStart = DateTime(2026, 9, 7);
  DateTime get semesterStart => _semesterStart;

  List<BellSlot> _bells = ZutBellPresets.forCampus(ZutCampus.longhu);
  List<BellSlot> get bells => List.unmodifiable(_bells);

  List<Course> _courses = const [];
  List<Course> get courses => List.unmodifiable(_courses);

  ElectricityProfile _electricity = const ElectricityProfile();
  ElectricityProfile get electricity => _electricity;

  List<StudyTask> _tasks = const [];
  List<StudyTask> get tasks => List.unmodifiable(_tasks);

  List<FriendSchedule> _friends = const [];
  List<FriendSchedule> get friends => List.unmodifiable(_friends);

  List<ZutCalendarEvent> _customEvents = const [];
  List<ZutCalendarEvent> get customEvents => List.unmodifiable(_customEvents);

  List<GradeRecord> _grades = const [];
  List<GradeRecord> get grades => List.unmodifiable(_grades);

  List<ExamItem> _exams = const [];
  List<ExamItem> get exams => List.unmodifiable(_exams);

  List<ScheduleAdjustment> _adjustments = const [];
  List<ScheduleAdjustment> get adjustments => List.unmodifiable(_adjustments);

  List<PickupItem> _pickups = const [];
  List<PickupItem> get pickups => List.unmodifiable(_pickups);

  List<SemesterArchive> _archives = const [];
  List<SemesterArchive> get archives => List.unmodifiable(_archives);

  IdleClassroomSnapshot? _idleClassrooms;
  IdleClassroomSnapshot? get idleClassrooms => _idleClassrooms;

  String? _wallpaperPath;
  String? get wallpaperPath => _wallpaperPath;

  double _wallpaperOpacity = 0.28;
  double get wallpaperOpacity => _wallpaperOpacity;

  double _wallpaperBlur = 4.0;
  double get wallpaperBlur => _wallpaperBlur;

  double _gridRowHeight = 64.0;
  double get gridRowHeight => _gridRowHeight;

  double _gridCardRadius = 13.0;
  double get gridCardRadius => _gridCardRadius;

  double _gridCardOpacity = 0.92;
  double get gridCardOpacity => _gridCardOpacity;

  bool _showNonCurrentWeek = true;
  bool get showNonCurrentWeek => _showNonCurrentWeek;

  bool _showWeekend = false;
  bool get showWeekend => _showWeekend;

  bool _glassEffect = true;
  bool get glassEffect => _glassEffect;

  List<String> _homeOrder = const [
    'countdown',
    'today_classes',
    'electricity',
    'cat',
    'tomorrow',
  ];
  List<String> get homeOrder => List.unmodifiable(_homeOrder);

  bool _showCat = true;
  bool get showCat => _showCat;

  int _catPets = 0;
  int get catPets => _catPets;

  String _userNickname = '中工同学';
  String get userNickname => _userNickname;

  bool _reminderEnabled = false;
  bool get reminderEnabled => _reminderEnabled;

  int _reminderLeadMinutes = 15;
  int get reminderLeadMinutes => _reminderLeadMinutes;

  int _scheduledReminderCount = 0;
  int get scheduledReminderCount => _scheduledReminderCount;

  CampusWeather? _weather;
  CampusWeather? get weather => _weather;

  bool _syncingElectricity = false;
  bool get syncingElectricity => _syncingElectricity;

  static const List<String> _catQuotes = [
    '早八不迟到，龙湖的风都为你让路！',
    '记得看看宿舍还剩多少度电，别半夜断电呀~',
    '下课去南苑二楼吃顿好的，学习更有劲！',
    '博学弘德，自强不息，今天也是闪闪发光的中工人！',
    '图书馆今天空位不少，带个保温杯去自习吧。',
    '摸摸橘猫头，这学期高数和专业课稳稳高分！',
  ];

  String get catMessage => _catQuotes[_catPets % _catQuotes.length];

  int get currentWeek =>
      ZutAcademicCalendar.weekNumberFor(_semesterStart, DateTime.now())
          .clamp(1, 24);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;

    _campus = ZutCampus.fromName(p.getString(_kCampus));
    if (p.getBool(_kAppliedLiquidGlassV3) != true) {
      _palette = ZutPalette.obsidianEmerald;
      _backdropPreset = ZutBackdropPreset.obsidianMatrix;
      _themeMode = ThemeMode.dark;
      await p.setString(_kPalette, _palette.name);
      await p.setString(_kBackdropPreset, _backdropPreset.name);
      await p.setString(_kThemeMode, _themeMode.name);
      await p.setBool(_kAppliedLiquidGlassV3, true);
    } else {
      _palette = ZutPalette.fromName(p.getString(_kPalette));
      _backdropPreset = ZutBackdropPreset.fromName(
        p.getString(_kBackdropPreset),
      );
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == p.getString(_kThemeMode),
        orElse: () => ThemeMode.dark,
      );
    }

    final startRaw = p.getString(_kSemesterStart);
    if (startRaw != null) {
      _semesterStart = DateTime.tryParse(startRaw) ?? _semesterStart;
    } else {
      _semesterStart = ZutAcademicCalendar.activeTermFor(DateTime.now()).startDate;
    }

    final bellsRaw = p.getString(_kBells);
    if (bellsRaw != null) {
      try {
        final decoded = jsonDecode(bellsRaw) as List;
        _bells = decoded
            .whereType<Map>()
            .map((e) => BellSlot.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {
        _bells = ZutBellPresets.forCampus(_campus);
      }
    } else {
      _bells = ZutBellPresets.forCampus(_campus);
    }

    _courses = _readList(p.getString(_kCourses), Course.fromJson);
    _tasks = _readList(p.getString(_kTasks), StudyTask.fromJson);
    _friends = _readList(p.getString(_kFriends), FriendSchedule.fromJson);
    _customEvents = _readList(
      p.getString(_kCustomEvents),
      ZutCalendarEvent.fromJson,
    );
    _grades = _readList(p.getString(_kGrades), GradeRecord.fromJson);
    _exams = _readList(p.getString(_kExams), ExamItem.fromJson);
    _adjustments = _readList(
      p.getString(_kAdjustments),
      ScheduleAdjustment.fromJson,
    );
    _pickups = _readList(p.getString(_kPickups), PickupItem.fromJson);
    _archives = _readList(p.getString(_kArchives), SemesterArchive.fromJson);

    final elecRaw = p.getString(_kElectricity);
    if (elecRaw != null) {
      try {
        _electricity = ElectricityProfile.fromJson(
          Map<String, dynamic>.from(jsonDecode(elecRaw) as Map),
        );
        if (_electricity.ecProxyUrl.trim().isEmpty &&
            !_electricity.hasEcAuth &&
            !_electricity.hasCustomEndpoint) {
          _electricity = _electricity.copyWith(
            ecProxyUrl: ElectricityProfile.defaultProxyUrl,
          );
        }
      } catch (_) {}
    }

    final idleRaw = p.getString(_kIdleClassrooms);
    if (idleRaw != null) {
      try {
        _idleClassrooms = IdleClassroomSnapshot.fromJson(
          Map<String, dynamic>.from(jsonDecode(idleRaw) as Map),
        );
      } catch (_) {}
    }

    _wallpaperPath = p.getString(_kWallpaperPath);
    _wallpaperOpacity = p.getDouble(_kWallpaperOpacity) ?? 0.28;
    _wallpaperBlur = p.getDouble(_kWallpaperBlur) ?? 4.0;
    _gridRowHeight = p.getDouble(_kGridRowHeight) ?? 64.0;
    _gridCardRadius = p.getDouble(_kGridCardRadius) ?? 13.0;
    _gridCardOpacity = p.getDouble(_kGridCardOpacity) ?? 0.92;
    _showNonCurrentWeek = p.getBool(_kShowNonCurrentWeek) ?? true;
    _showWeekend = p.getBool(_kShowWeekend) ?? false;
    _glassEffect = p.getBool(_kGlassEffect) ?? true;
    _homeOrder = p.getStringList(_kHomeOrder) ?? _homeOrder;
    _showCat = p.getBool(_kShowCat) ?? true;
    _catPets = p.getInt(_kCatPets) ?? 0;
    _userNickname = p.getString(_kUserNick) ?? '中工同学';
    _reminderEnabled = p.getBool(_kReminderEnabled) ?? false;
    _reminderLeadMinutes = p.getInt(_kReminderLeadMinutes) ?? 15;

    if (p.getBool(_kHasSeeded) != true) {
      _seedStarterData();
      await p.setBool(_kHasSeeded, true);
      await _persistAll();
    }

    _ready = true;
    notifyListeners();
    refreshWeather();
    _syncWidgets();
  }

  void _seedStarterData() {
    final now = DateTime.now();
    _courses = [
      const Course(
        id: 'demo-1',
        name: '高等数学（示例）',
        teacher: '张老师',
        room: '3号教学组团 302',
        dayOfWeek: 1,
        startSection: 1,
        endSection: 2,
        weeks: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
        colorIndex: 0,
        credit: 4,
      ),
      const Course(
        id: 'demo-2',
        name: '数据结构与算法（示例）',
        teacher: '李老师',
        room: '2号教学组团 205',
        dayOfWeek: 2,
        startSection: 3,
        endSection: 4,
        weeks: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
        colorIndex: 1,
        credit: 3.5,
      ),
      const Course(
        id: 'demo-3',
        name: '大学英语（示例）',
        teacher: '王老师',
        room: '4号教学楼 210',
        dayOfWeek: 3,
        startSection: 5,
        endSection: 6,
        weeks: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
        colorIndex: 2,
        credit: 2,
      ),
      const Course(
        id: 'demo-4',
        name: '计算机网络（示例）',
        teacher: '刘老师',
        room: '3号教学组团 412',
        dayOfWeek: 4,
        startSection: 1,
        endSection: 2,
        weeks: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
        colorIndex: 3,
        credit: 3,
      ),
      const Course(
        id: 'demo-5',
        name: '体育与健康（示例）',
        teacher: '陈老师',
        room: '龙湖田径场',
        dayOfWeek: 5,
        startSection: 7,
        endSection: 8,
        weeks: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
        colorIndex: 4,
        credit: 1,
      ),
    ];

    _electricity = ElectricityProfile(
      building: '南苑10号楼',
      roomNo: '512',
      lowThresholdKwh: 15.0,
      readings: [
        ElectricityReading(
          kwh: 74.5,
          recordedAt: now.subtract(const Duration(days: 12)),
          source: '初始记录',
        ),
        ElectricityReading(
          kwh: 66.2,
          recordedAt: now.subtract(const Duration(days: 9)),
          source: '初始记录',
        ),
        ElectricityReading(
          kwh: 57.8,
          recordedAt: now.subtract(const Duration(days: 6)),
          source: '初始记录',
        ),
        ElectricityReading(
          kwh: 48.6,
          recordedAt: now.subtract(const Duration(days: 3)),
          source: '初始记录',
        ),
        ElectricityReading(
          kwh: 41.2,
          recordedAt: now.subtract(const Duration(hours: 4)),
          source: '初始记录',
        ),
      ],
    );

    _tasks = [
      StudyTask(
        id: 'task-1',
        title: '从教务系统导入我的真实课表',
        courseName: '新手引导',
        dueAt: now.add(const Duration(days: 1)),
        priority: TaskPriority.important,
        note: '点击课表页右上角「教务导入」，登录后一键同步 jw.zut.edu.cn 课表',
      ),
      StudyTask(
        id: 'task-2',
        title: '大学英语四六级 / 期末备考倒计时',
        courseName: '考试提醒',
        dueAt: now.add(const Duration(days: 28)),
        isExam: true,
        priority: TaskPriority.urgent,
      ),
    ];
  }

  List<T> _readList<T>(String? raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persistAll() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString(_kCampus, _campus.name);
    await p.setString(_kPalette, _palette.name);
    await p.setString(_kBackdropPreset, _backdropPreset.name);
    await p.setString(_kThemeMode, _themeMode.name);
    await p.setString(_kSemesterStart, _semesterStart.toIso8601String());
    await p.setString(
      _kBells,
      jsonEncode(_bells.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kCourses,
      jsonEncode(_courses.map((e) => e.toJson()).toList()),
    );
    await p.setString(_kElectricity, jsonEncode(_electricity.toJson()));
    await p.setString(
      _kTasks,
      jsonEncode(_tasks.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kFriends,
      jsonEncode(_friends.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kCustomEvents,
      jsonEncode(_customEvents.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kGrades,
      jsonEncode(_grades.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kExams,
      jsonEncode(_exams.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kAdjustments,
      jsonEncode(_adjustments.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kPickups,
      jsonEncode(_pickups.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      _kArchives,
      jsonEncode(_archives.map((e) => e.toJson()).toList()),
    );
    if (_wallpaperPath == null) {
      await p.remove(_kWallpaperPath);
    } else {
      await p.setString(_kWallpaperPath, _wallpaperPath!);
    }
    await p.setDouble(_kWallpaperOpacity, _wallpaperOpacity);
    await p.setDouble(_kWallpaperBlur, _wallpaperBlur);
    await p.setDouble(_kGridRowHeight, _gridRowHeight);
    await p.setDouble(_kGridCardRadius, _gridCardRadius);
    await p.setDouble(_kGridCardOpacity, _gridCardOpacity);
    await p.setBool(_kShowNonCurrentWeek, _showNonCurrentWeek);
    await p.setBool(_kShowWeekend, _showWeekend);
    await p.setBool(_kGlassEffect, _glassEffect);
    await p.setStringList(_kHomeOrder, _homeOrder);
    await p.setBool(_kShowCat, _showCat);
    await p.setInt(_kCatPets, _catPets);
    await p.setString(_kUserNick, _userNickname);
    await p.setBool(_kReminderEnabled, _reminderEnabled);
    await p.setInt(_kReminderLeadMinutes, _reminderLeadMinutes);
  }

  Future<void> _syncReminders() async {
    if (!_reminderEnabled) {
      _scheduledReminderCount = 0;
      await ClassReminderBridge.cancelAll();
      return;
    }
    final planned = ClassReminderPlanner.buildUpcoming(
      courses: _courses,
      bells: _bells,
      semesterStart: _semesterStart,
      adjustments: _adjustments,
      leadMinutes: _reminderLeadMinutes,
      campusLabel: _campus.label,
    );
    _scheduledReminderCount = await ClassReminderBridge.scheduleReminders(
      planned,
    );
  }

  Future<bool> setReminderEnabled(bool enabled) async {
    if (enabled && ClassReminderBridge.isSupported) {
      final granted = await ClassReminderBridge.requestPermission();
      if (!granted) {
        _reminderEnabled = false;
        _scheduledReminderCount = 0;
        notifyListeners();
        await _persistAll();
        return false;
      }
    }
    _reminderEnabled = enabled;
    await _persistAll();
    await _syncReminders();
    notifyListeners();
    return true;
  }

  Future<void> setReminderLeadMinutes(int minutes) async {
    _reminderLeadMinutes = minutes.clamp(1, 180);
    await _persistAll();
    await _syncReminders();
    notifyListeners();
  }

  Future<bool> sendTestReminder() async {
    if (ClassReminderBridge.isSupported) {
      final granted = await ClassReminderBridge.requestPermission();
      if (!granted) return false;
    }
    return ClassReminderBridge.sendTestNotification(
      leadMinutes: _reminderLeadMinutes,
      campusLabel: _campus.label,
    );
  }

  Future<void> _syncWidgets() async {
    await ZutWidgetBridge.syncAll(
      courses: _courses,
      bells: _bells,
      semesterStart: _semesterStart,
      campus: _campus,
      electricity: _electricity,
      catMessage: catMessage,
      catPets: _catPets,
      paletteName: _palette.name,
    );
    await _syncReminders();
  }

  Future<void> refreshWeather() async {
    final w = await ZutWeatherService.fetch(_campus);
    if (w != null) {
      _weather = w;
      notifyListeners();
    }
  }

  Future<void> setCampus(ZutCampus campus, {bool resetBells = true}) async {
    _campus = campus;
    if (resetBells) {
      _bells = ZutBellPresets.forCampus(campus);
    }
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
    refreshWeather();
  }

  Future<void> updateBellSlot(BellSlot updated) async {
    _bells = [
      for (final slot in _bells)
        slot.section == updated.section ? updated : slot,
    ];
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> setPalette(ZutPalette palette) async {
    _palette = palette;
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> setBackdropPreset(ZutBackdropPreset preset) async {
    _backdropPreset = preset;
    notifyListeners();
    await _persistAll();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _persistAll();
  }

  Future<void> setSemesterStart(DateTime date) async {
    _semesterStart = DateTime(date.year, date.month, date.day);
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> setWallpaper(
    String? path, {
    double? opacity,
    double? blur,
  }) async {
    _wallpaperPath = path;
    if (opacity != null) _wallpaperOpacity = opacity.clamp(0.05, 0.85);
    if (blur != null) _wallpaperBlur = blur.clamp(0.0, 20.0);
    notifyListeners();
    await _persistAll();
  }

  Future<void> updateAppearance({
    double? gridRowHeight,
    double? gridCardRadius,
    double? gridCardOpacity,
    double? wallpaperBlur,
    bool? showNonCurrentWeek,
    bool? showWeekend,
    bool? glassEffect,
  }) async {
    if (gridRowHeight != null) {
      _gridRowHeight = gridRowHeight.clamp(50.0, 88.0);
    }
    if (gridCardRadius != null) {
      _gridCardRadius = gridCardRadius.clamp(6.0, 20.0);
    }
    if (gridCardOpacity != null) {
      _gridCardOpacity = gridCardOpacity.clamp(0.55, 1.0);
    }
    if (wallpaperBlur != null) {
      _wallpaperBlur = wallpaperBlur.clamp(0.0, 20.0);
    }
    if (showNonCurrentWeek != null) _showNonCurrentWeek = showNonCurrentWeek;
    if (showWeekend != null) _showWeekend = showWeekend;
    if (glassEffect != null) _glassEffect = glassEffect;
    notifyListeners();
    await _persistAll();
  }

  Future<void> setHomeOrder(List<String> order) async {
    _homeOrder = List<String>.from(order);
    notifyListeners();
    await _persistAll();
  }

  Future<void> setShowCat(bool show) async {
    _showCat = show;
    notifyListeners();
    await _persistAll();
  }

  Future<void> petCat() async {
    _catPets += 1;
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> setUserNickname(String nickname) async {
    _userNickname = nickname.trim().isEmpty ? '中工同学' : nickname.trim();
    notifyListeners();
    await _persistAll();
  }

  // --- Courses ---

  Future<void> replaceCourses(List<Course> next) async {
    _courses = List<Course>.from(next);
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> upsertCourse(Course course) async {
    final idx = _courses.indexWhere((c) => c.id == course.id);
    if (idx >= 0) {
      final copy = List<Course>.from(_courses);
      copy[idx] = course;
      _courses = copy;
    } else {
      _courses = [..._courses, course];
    }
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> deleteCourse(String id) async {
    _courses = _courses.where((c) => c.id != id).toList();
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  // --- Electricity ---

  Future<void> updateElectricityProfile(ElectricityProfile next) async {
    _electricity = next;
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> addElectricityReading(
    double kwh, {
    String source = '手动记录',
    bool isRecharge = false,
  }) async {
    final nextReadings = [
      ..._electricity.readings,
      ElectricityReading(
        kwh: kwh,
        recordedAt: DateTime.now(),
        source: source,
        isRecharge: isRecharge,
      ),
    ];
    _electricity = _electricity.copyWith(readings: nextReadings);
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<String> syncElectricityNow() async {
    _syncingElectricity = true;
    notifyListeners();
    try {
      final res = await ZutElectricityService.fetchFromProfile(_electricity);
      if (res.roomName.isNotEmpty && _electricity.ecRoomName.isEmpty) {
        _electricity = _electricity.copyWith(ecRoomName: res.roomName);
      }
      await addElectricityReading(res.kwh, source: res.source);
      return '同步成功（${res.source}）：当前剩余 ${res.kwh.toStringAsFixed(1)} 度';
    } finally {
      _syncingElectricity = false;
      notifyListeners();
    }
  }

  Future<void> saveIdleClassrooms(IdleClassroomSnapshot snapshot) async {
    _idleClassrooms = snapshot;
    notifyListeners();
    await _prefs?.setString(_kIdleClassrooms, jsonEncode(snapshot.toJson()));
  }

  // --- Tasks ---

  Future<void> upsertTask(StudyTask task) async {
    final idx = _tasks.indexWhere((t) => t.id == task.id);
    if (idx >= 0) {
      final copy = List<StudyTask>.from(_tasks);
      copy[idx] = task;
      _tasks = copy;
    } else {
      _tasks = [task, ..._tasks];
    }
    notifyListeners();
    await _persistAll();
  }

  Future<void> toggleTask(String id) async {
    _tasks = [
      for (final t in _tasks)
        t.id == id ? t.copyWith(completed: !t.completed) : t,
    ];
    notifyListeners();
    await _persistAll();
  }

  Future<void> deleteTask(String id) async {
    _tasks = _tasks.where((t) => t.id != id).toList();
    notifyListeners();
    await _persistAll();
  }

  // --- Calendar Custom Events ---

  Future<void> addCustomEvent(ZutCalendarEvent event) async {
    _customEvents = [..._customEvents, event];
    notifyListeners();
    await _persistAll();
  }

  Future<void> deleteCustomEvent(String id) async {
    _customEvents = _customEvents.where((e) => e.id != id).toList();
    notifyListeners();
    await _persistAll();
  }

  // --- Friends ---

  Future<void> addFriendSchedule(FriendSchedule friend) async {
    _friends = [friend, ..._friends];
    notifyListeners();
    await _persistAll();
  }

  Future<void> deleteFriend(String id) async {
    _friends = _friends.where((f) => f.id != id).toList();
    notifyListeners();
    await _persistAll();
  }

  // --- Grades & GPA ---

  Future<void> replaceGrades(List<GradeRecord> next) async {
    _grades = GradeParser.deduplicateAndSort(next);
    notifyListeners();
    await _persistAll();
  }

  Future<void> mergeGrades(List<GradeRecord> incoming) async {
    _grades = GradeParser.deduplicateAndSort([..._grades, ...incoming]);
    notifyListeners();
    await _persistAll();
  }

  Future<void> upsertGrade(GradeRecord record) async {
    final idx = _grades.indexWhere((g) => g.id == record.id);
    if (idx >= 0) {
      final copy = List<GradeRecord>.from(_grades);
      copy[idx] = record;
      _grades = copy;
    } else {
      _grades = [record, ..._grades];
    }
    notifyListeners();
    await _persistAll();
  }

  Future<void> deleteGrade(String id) async {
    _grades = _grades.where((g) => g.id != id).toList();
    notifyListeners();
    await _persistAll();
  }

  // --- Official Exams ---

  Future<void> replaceExams(List<ExamItem> next) async {
    _exams = List<ExamItem>.from(next);
    notifyListeners();
    await _persistAll();
  }

  Future<void> upsertExam(ExamItem exam) async {
    final idx = _exams.indexWhere((e) => e.id == exam.id);
    if (idx >= 0) {
      final copy = List<ExamItem>.from(_exams);
      copy[idx] = exam;
      _exams = copy;
    } else {
      _exams = [..._exams, exam];
    }
    notifyListeners();
    await _persistAll();
  }

  Future<void> deleteExam(String id) async {
    _exams = _exams.where((e) => e.id != id).toList();
    notifyListeners();
    await _persistAll();
  }

  // --- Statutory Holiday Swaps & Makeup Days ---

  AdjustedDayResult resolveDayCourses(DateTime date) {
    return ScheduleAdjustmentResolver.resolve(
      allCourses: _courses,
      semesterStart: _semesterStart,
      date: date,
      adjustments: _adjustments,
    );
  }

  Future<void> upsertAdjustment(ScheduleAdjustment adj) async {
    final copy = _adjustments.where((a) => a.dateKey != adj.dateKey).toList()
      ..add(adj)
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    _adjustments = copy;
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> deleteAdjustment(String dateKey) async {
    _adjustments = _adjustments.where((a) => a.dateKey != dateKey).toList();
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  // --- Express Pickup Codes ---

  Future<void> addPickup(PickupItem item) async {
    _pickups = [item, ..._pickups];
    notifyListeners();
    await _persistAll();
  }

  Future<void> togglePickup(String id) async {
    _pickups = [
      for (final p in _pickups)
        p.id == id ? p.copyWith(pickedUp: !p.pickedUp) : p,
    ];
    notifyListeners();
    await _persistAll();
  }

  Future<void> deletePickup(String id) async {
    _pickups = _pickups.where((p) => p.id != id).toList();
    notifyListeners();
    await _persistAll();
  }

  // --- Multi-Semester Archives ---

  Future<void> saveCurrentArchive(String name) async {
    final archive = SemesterArchive(
      id: 'arc_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isEmpty ? '未命名学期' : name.trim(),
      semesterStart: _semesterStart,
      courses: List<Course>.from(_courses),
      savedAt: DateTime.now(),
    );
    _archives = [archive, ..._archives];
    notifyListeners();
    await _persistAll();
  }

  Future<void> loadArchive(SemesterArchive archive) async {
    _semesterStart = archive.semesterStart;
    _courses = List<Course>.from(archive.courses);
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }

  Future<void> deleteArchive(String id) async {
    _archives = _archives.where((a) => a.id != id).toList();
    notifyListeners();
    await _persistAll();
  }

  // --- Backup & Restore ---

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'zutclass',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'campus': _campus.name,
      'palette': _palette.name,
      'semesterStart': _semesterStart.toIso8601String(),
      'bells': _bells.map((e) => e.toJson()).toList(),
      'courses': _courses.map((e) => e.toJson()).toList(),
      'electricity': _electricity.toJson(),
      'tasks': _tasks.map((e) => e.toJson()).toList(),
      'friends': _friends.map((e) => e.toJson()).toList(),
      'customEvents': _customEvents.map((e) => e.toJson()).toList(),
      'grades': _grades.map((e) => e.toJson()).toList(),
      'exams': _exams.map((e) => e.toJson()).toList(),
      'adjustments': _adjustments.map((e) => e.toJson()).toList(),
      'pickups': _pickups.map((e) => e.toJson()).toList(),
      'archives': _archives.map((e) => e.toJson()).toList(),
    });
  }

  Future<void> importBackupJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['app'] != 'zutclass') {
      throw const FormatException('不是有效的中工课表备份文件');
    }
    final map = Map<String, dynamic>.from(decoded);
    _campus = ZutCampus.fromName(map['campus'] as String?);
    _palette = ZutPalette.fromName(map['palette'] as String?);
    if (map['semesterStart'] is String) {
      _semesterStart =
          DateTime.tryParse(map['semesterStart'] as String) ?? _semesterStart;
    }
    if (map['bells'] is List) {
      _bells = (map['bells'] as List)
          .whereType<Map>()
          .map((e) => BellSlot.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['courses'] is List) {
      _courses = (map['courses'] as List)
          .whereType<Map>()
          .map((e) => Course.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['electricity'] is Map) {
      _electricity = ElectricityProfile.fromJson(
        Map<String, dynamic>.from(map['electricity'] as Map),
      );
    }
    if (map['tasks'] is List) {
      _tasks = (map['tasks'] as List)
          .whereType<Map>()
          .map((e) => StudyTask.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['friends'] is List) {
      _friends = (map['friends'] as List)
          .whereType<Map>()
          .map((e) => FriendSchedule.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['customEvents'] is List) {
      _customEvents = (map['customEvents'] as List)
          .whereType<Map>()
          .map((e) => ZutCalendarEvent.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['grades'] is List) {
      _grades = (map['grades'] as List)
          .whereType<Map>()
          .map((e) => GradeRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['exams'] is List) {
      _exams = (map['exams'] as List)
          .whereType<Map>()
          .map((e) => ExamItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['adjustments'] is List) {
      _adjustments = (map['adjustments'] as List)
          .whereType<Map>()
          .map((e) => ScheduleAdjustment.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['pickups'] is List) {
      _pickups = (map['pickups'] as List)
          .whereType<Map>()
          .map((e) => PickupItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (map['archives'] is List) {
      _archives = (map['archives'] as List)
          .whereType<Map>()
          .map((e) => SemesterArchive.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    notifyListeners();
    await _persistAll();
    await _syncWidgets();
  }
}
