import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/state/app_controller.dart';
import 'theme/app_theme.dart';
import 'ui/screens/campus_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/study_screen.dart';
import 'ui/screens/today_screen.dart';
import 'ui/screens/week_schedule_screen.dart';
import 'ui/widgets/glass_card.dart';

class ZutClassApp extends StatelessWidget {
  const ZutClassApp({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    return MaterialApp(
      title: '中工课表',
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ZutAppTheme.build(controller.palette, Brightness.light),
      darkTheme: ZutAppTheme.build(controller.palette, Brightness.dark),
      themeMode: controller.themeMode,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _navChannel = MethodChannel('cn.edu.zut.zutclass/navigation');

  int _index = 0;
  int _studySubTab = 0;
  int _campusSubTab = 0;
  String? _pendingSharedImagePath;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _navChannel.setMethodCallHandler((call) async {
        if (call.method == 'onRoute' && call.arguments is String) {
          _applyExternalRoute(call.arguments as String);
        } else if (call.method == 'onSharedImage' && call.arguments is String) {
          _handleSharedImage(call.arguments as String);
        }
      });
      _navChannel
          .invokeMethod<String>('getInitialRoute')
          .then((route) {
            if (route != null && route.isNotEmpty) {
              _applyExternalRoute(route);
            }
          })
          .catchError((_) {});
      _navChannel
          .invokeMethod<String>('getInitialSharedImage')
          .then((path) {
            if (path != null && path.isNotEmpty) {
              _handleSharedImage(path);
            }
          })
          .catchError((_) {});
    }
  }

  void _handleSharedImage(String path) {
    if (!mounted) return;
    setState(() {
      _pendingSharedImagePath = path;
      _campusSubTab = 0;
      _index = 3;
    });
  }

  void _applyExternalRoute(String route) {
    if (!mounted) return;
    switch (route) {
      case 'week':
        setState(() => _index = 1);
      case 'electricity':
        _openCampusTab(0);
      case 'pickup':
        _openCampusTab(1);
      case 'today':
        setState(() => _index = 0);
    }
  }

  static const _tabs = [
    (label: '档案', icon: Icons.layers_outlined, active: Icons.layers_rounded),
    (
      label: '课表',
      icon: Icons.grid_view_outlined,
      active: Icons.grid_view_rounded,
    ),
    (
      label: '学习',
      icon: Icons.auto_stories_outlined,
      active: Icons.auto_stories_rounded,
    ),
    (
      label: '校园',
      icon: Icons.explore_outlined,
      active: Icons.explore_rounded,
    ),
    (
      label: '设置',
      icon: Icons.tune_outlined,
      active: Icons.tune_rounded,
    ),
  ];

  void _openStudyTab(int subTab) {
    setState(() {
      _studySubTab = subTab;
      _index = 2;
    });
  }

  void _openCampusTab(int subTab) {
    setState(() {
      _campusSubTab = subTab;
      _index = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final brightness = Theme.of(context).brightness;
    final accent = Theme.of(context).colorScheme.primary;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 840;
    final wallpaper = controller.wallpaperPath;
    final hasWallpaper =
        !kIsWeb && wallpaper != null && File(wallpaper).existsSync();

    final pages = [
      TodayScreen(
        onOpenElectricity: () => _openCampusTab(0),
        onOpenWeek: () => setState(() => _index = 1),
        onOpenGrades: () => _openStudyTab(0),
        onOpenPickups: () => _openCampusTab(1),
        onOpenTasks: () => _openStudyTab(1),
      ),
      const WeekScheduleScreen(),
      StudyScreen(
        initialSubTab: _studySubTab,
        onSubTabChanged: (t) => _studySubTab = t,
      ),
      CampusScreen(
        initialSubTab: _campusSubTab,
        onSubTabChanged: (t) => _campusSubTab = t,
        pendingSharedImagePath: _pendingSharedImagePath,
        onSharedImageHandled: () {
          if (mounted) setState(() => _pendingSharedImagePath = null);
        },
      ),
      const SettingsScreen(),
    ];

    final overlayStyle = brightness == Brightness.dark
        ? SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          )
        : SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Stack(
      children: [
        Positioned.fill(
          child: ZutBackdropCanvas(
            preset: controller.backdropPreset,
            brightness: brightness,
            accentColor: accent,
          ),
        ),
        if (hasWallpaper)
          Positioned.fill(
            child: Opacity(
              opacity: controller.wallpaperOpacity,
              child: controller.wallpaperBlur > 0.2
                  ? ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: controller.wallpaperBlur,
                        sigmaY: controller.wallpaperBlur,
                      ),
                      child: Image.file(
                        File(wallpaper),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    )
                  : Image.file(
                      File(wallpaper),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
            ),
          ),
        Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: !wide,
          body: Row(
            children: [
              if (wide)
                NavigationRail(
                  extended: width >= 1100,
                  backgroundColor: Colors.transparent,
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: [
                    for (final tab in _tabs)
                      NavigationRailDestination(
                        icon: Icon(tab.icon),
                        selectedIcon: Icon(tab.active),
                        label: Text(tab.label),
                      ),
                  ],
                ),
              Expanded(
                child: IndexedStack(index: _index, children: pages),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : _buildObsidianGlassDock(context, controller),
        ),
      ],
      ),
    );
  }

  Widget _buildObsidianGlassDock(
    BuildContext context,
    AppController controller,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = controller.glassEffect;

    Widget bar = Container(
      height: 60,
      decoration: BoxDecoration(
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF171D1A).withValues(alpha: useBlur ? 0.84 : 0.97),
                  const Color(0xFF0C100E).withValues(alpha: useBlur ? 0.90 : 0.99),
                ],
              )
            : null,
        color: isDark
            ? null
            : Colors.white.withValues(alpha: useBlur ? 0.88 : 0.98),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.14 : 0.08,
          ),
          width: 0.95,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF3A527A)).withValues(
              alpha: isDark ? 0.56 : 0.11,
            ),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _index = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: _index == i
                        ? scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                    border: _index == i
                        ? Border.all(
                            color: scheme.primary.withValues(
                              alpha: isDark ? 0.45 : 0.25,
                            ),
                            width: 0.85,
                          )
                        : null,
                    boxShadow: _index == i && isDark
                        ? [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.22),
                              blurRadius: 14,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _index == i ? _tabs[i].active : _tabs[i].icon,
                        size: 20,
                        color: _index == i
                            ? scheme.primary
                            : scheme.onSurfaceVariant.withValues(alpha: 0.72),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _tabs[i].label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: _index == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _index == i
                              ? scheme.primary
                              : scheme.onSurfaceVariant.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (useBlur) {
      bar = ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: bar,
        ),
      );
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: bar,
    );
  }
}
