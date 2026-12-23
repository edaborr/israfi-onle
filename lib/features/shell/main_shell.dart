import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session/session_controller.dart';
import '../reports/reports_screen.dart';

import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../stock/stock_screen.dart';
import '../suggestions/suggestions_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _refreshTick = 0;

  void _navigateToTab(int tabIndex) {
    setState(() {
      _index = tabIndex;
      _refreshTick++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final canReport = context.watch<SessionController>().canManageProducts;

    // Sekme numaraları sabit: 0 Ana Sayfa, 1 Stok, 2 Öneri, 3 Profil, 4 Rapor.
    final tabs = [0, 1, 2, if (canReport) 4, 3];
    final current = tabs.contains(_index) ? _index : 0;

    Widget screenFor(int id) => switch (id) {
      0 => HomeScreen(onNavigateTab: _navigateToTab, refreshTick: _refreshTick),
      1 => StockScreen(refreshTick: _refreshTick),
      2 => SuggestionsScreen(refreshTick: _refreshTick),
      4 => ReportsScreen(refreshTick: _refreshTick),
      _ => const ProfileScreen(),
    };

    NavigationDestination destinationFor(int id) {
      final (icon, selected, label) = switch (id) {
        0 => (Icons.home_outlined, Icons.home_rounded, 'Ana Sayfa'),
        1 => (Icons.inventory_2_outlined, Icons.inventory_2, 'Stoklarım'),
        2 => (Icons.lightbulb_outline, Icons.lightbulb, 'Öneriler'),
        4 => (Icons.bar_chart_outlined, Icons.bar_chart, 'Raporlar'),
        _ => (Icons.person_outline, Icons.person, 'Profil'),
      };
      return NavigationDestination(
        icon: Icon(icon),
        selectedIcon: Icon(selected),
        label: label,
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: tabs.indexOf(current),
        children: [
          for (final id in tabs)
            KeyedSubtree(key: ValueKey(id), child: screenFor(id)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabs.indexOf(current),
        onDestinationSelected: (i) => _navigateToTab(tabs[i]),
        destinations: [for (final id in tabs) destinationFor(id)],
      ),
    );
  }
}
