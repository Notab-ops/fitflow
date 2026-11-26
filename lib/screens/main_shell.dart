import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'stats_screen.dart';

/// Contenedor de las 4 secciones principales (panel, historial, stats, perfil).
/// Responsivo: barra inferior en móvil, rail lateral en tablet/landscape.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _labels = ['Panel', 'Historial', 'Estadísticas', 'Perfil'];
  static const _icons = [
    Icons.dashboard_rounded,
    Icons.timeline_rounded,
    Icons.insights_rounded,
    Icons.person_rounded,
  ];

  static const _screens = [
    DashboardScreen(),
    HistoryScreen(),
    StatsScreen(),
    ProfileScreen(),
  ];

  void _onSelect(int i) {
    if (i != _index) setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 720;
      final body = IndexedStack(index: _index, children: _screens);

      if (wide) {
        final extended = c.maxWidth >= 1000;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Row(
            children: [
              SafeArea(
                child: NavigationRail(
                  backgroundColor: Colors.transparent,
                  selectedIndex: _index,
                  onDestinationSelected: _onSelect,
                  extended: extended,
                  labelType: extended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  indicatorColor: AppColors.lime.withValues(alpha: 0.15),
                  selectedIconTheme:
                  const IconThemeData(color: AppColors.lime),
                  unselectedIconTheme:
                  const IconThemeData(color: AppColors.textMuted),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppColors.lime,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  unselectedLabelTextStyle: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                  destinations: [
                    for (var i = 0; i < _labels.length; i++)
                      NavigationRailDestination(
                        icon: Icon(_icons[i]),
                        selectedIcon: Icon(_icons[i], color: AppColors.lime),
                        label: Text(_labels[i]),
                      ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1, color: AppColors.outline),
              Expanded(
                child: SafeArea(left: false, child: body),
              ),
            ],
          ),
        );
      }

      return Scaffold(
        backgroundColor: AppColors.background,
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _onSelect,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.lime.withValues(alpha: 0.18),
          height: 68,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            for (var i = 0; i < _labels.length; i++)
              NavigationDestination(
                icon: Icon(_icons[i], color: AppColors.textMuted),
                selectedIcon: Icon(_icons[i], color: AppColors.lime),
                label: _labels[i],
              ),
          ],
        ),
      );
    });
  }
}