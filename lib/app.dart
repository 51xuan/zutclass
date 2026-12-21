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
          child: ZutBackdropCanvas(
            preset: controller.backdropPreset,
            brightness: brightness,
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
              : _buildSlimGlassDock(context, controller),
        ),
      ],
    );
  }

  Widget _buildSlimGlassDock(BuildContext context, AppController controller) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useBlur = controller.glassEffect;

    Widget bar = Container(
      height: 58,
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF141A24) : Colors.white).withValues(
          alpha: useBlur ? (isDark ? 0.80 : 0.88) : 0.98,
        ),
        borderRadius: BorderRadius.circular(29),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.white).withValues(
            alpha: isDark ? 0.10 : 0.95,
          ),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF3A527A)).withValues(
              alpha: isDark ? 0.36 : 0.11,
            ),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _index = i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: _index == i ? 1.12 : 1.0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        _index == i ? _tabs[i].active : _tabs[i].icon,
                        size: 21,
                        color: _index == i
                            ? scheme.primary
                            : scheme.onSurfaceVariant.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tabs[i].label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: _index == i
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: _index == i
                            ? scheme.primary
                            : scheme.onSurfaceVariant.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: _index == i ? 14 : 0,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    if (useBlur) {
      bar = ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: bar,
        ),
      );
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(22, 0, 22, 12),
      child: bar,
    );
  }
}
