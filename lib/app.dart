import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/state/app_controller.dart';
import 'theme/app_theme.dart';
import 'ui/screens/campus_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/study_screen.dart';
import 'ui/screens/today_screen.dart';
import 'ui/screens/week_schedule_screen.dart';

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
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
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
    (label: '今日', icon: Icons.today_outlined, active: Icons.today_rounded),
    (
      label: '课表',
      icon: Icons.calendar_view_week_outlined,
      active: Icons.calendar_view_week_rounded,
    ),
    (
      label: '学习',
      icon: Icons.menu_book_outlined,
      active: Icons.menu_book_rounded,
    ),
    (
      label: '校园',
      icon: Icons.account_balance_outlined,
      active: Icons.account_balance_rounded,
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
          child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
        ),
        if (hasWallpaper)
          Positioned.fill(
            child: Opacity(
              opacity: controller.wallpaperOpacity,
              child: Image.file(
                File(wallpaper),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: Row(
            children: [
              if (wide)
                NavigationRail(
                  extended: width >= 1100,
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
          bottomNavigationBar: wide ? null : _buildFloatingPillBar(context),
        ),
      ],
    );
  }

  Widget _buildFloatingPillBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Material(
        color: scheme.surfaceContainerLowest.withValues(alpha: 0.94),
        elevation: 6,
        shadowColor: scheme.shadow.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(32),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => setState(() => _index = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: _index == i
                            ? scheme.primaryContainer
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _index == i ? _tabs[i].active : _tabs[i].icon,
                            size: 22,
                            color: _index == i
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tabs[i].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: _index == i
                                  ? FontWeight.w700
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
        ),
      ),
    );
  }
}
