import 'dart:io';
import 'dart:ui';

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
  int _index = 0;
  int _campusSubTab = 0;

  static const _tabs = [
    (label: '今日', icon: Icons.wb_sunny_outlined, active: Icons.wb_sunny_rounded),
    (
      label: '课表',
      icon: Icons.calendar_view_week_outlined,
      active: Icons.calendar_view_week_rounded,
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
    final spec = controller.palette.resolve(brightness);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 840;
    final wallpaper = controller.wallpaperPath;
    final hasWallpaper = wallpaper != null && File(wallpaper).existsSync();

    final pages = [
      TodayScreen(
        onOpenElectricity: () => _openCampusTab(0),
        onOpenWeek: () => setState(() => _index = 1),
      ),
      const WeekScheduleScreen(),
      const StudyScreen(),
      CampusScreen(
        initialSubTab: _campusSubTab,
        onSubTabChanged: (t) => _campusSubTab = t,
      ),
      const SettingsScreen(),
    ];

    return Stack(
      children: [
        Positioned.fill(
          child: AmbientBackdrop(
            paper: spec.paper,
            glowA: spec.glowA,
            glowB: spec.glowB,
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
              : _buildFrostedPillBar(context, controller),
        ),
      ],
    );
  }

  Widget _buildFrostedPillBar(BuildContext context, AppController controller) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = controller.glassEffect;

    Widget bar = Container(
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF171C21) : Colors.white).withValues(
          alpha: useBlur ? (isDark ? 0.72 : 0.80) : 0.96,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.12 : 0.06,
          ),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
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
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: _index == i
                        ? scheme.primary.withValues(alpha: isDark ? 0.24 : 0.13)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _index == i ? _tabs[i].active : _tabs[i].icon,
                        size: 21,
                        color: _index == i
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _tabs[i].label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: _index == i
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: _index == i
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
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
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: bar,
        ),
      );
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: bar,
    );
  }
}
