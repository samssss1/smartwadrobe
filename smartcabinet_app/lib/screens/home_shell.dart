import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../widgets/liquid_glass_navbar.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'three_d_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static void selectTab(BuildContext context, int index) {
    final state = context.findAncestorStateOfType<_HomeShellState>();
    state?._setTab(index);
  }

  static void openHistoryForSensor(BuildContext context, String sensorKey) {
    HistoryScreen.requestedSensor.value = sensorKey;
    selectTab(context, 1);
  }

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _setTab(int i) {
    if (i >= 0 && i < 5 && i != _index) {
      setState(() => _index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    final items = [
      LiquidNavItem(
        label: s.navDashboard,
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
      ),
      LiquidNavItem(
        label: s.navHistory,
        icon: Icons.bar_chart_outlined,
        activeIcon: Icons.bar_chart_rounded,
      ),
      LiquidNavItem(
        label: s.navSettings,
        icon: Icons.tune_rounded,
        activeIcon: Icons.tune_rounded,
      ),
      LiquidNavItem(
        label: s.nav3d,
        icon: Icons.view_in_ar_outlined,
        activeIcon: Icons.view_in_ar_rounded,
      ),
      LiquidNavItem(
        label: s.navProfile,
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
    ];

    return Scaffold(
      // Ditempatkan langsung di atas Stack tanpa lapisan gradasi gelap penutup,
      // sehingga BackdropFilter benar-benar membiaskan kartu & warna yang di-scroll di belakangnya!
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _index,
              children: const [
                DashboardScreen(),
                HistoryScreen(),
                SettingsScreen(),
                ThreeDScreen(),
                ProfileScreen(),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: LiquidGlassFloatingNavBar(
                  items: items,
                  currentIndex: _index,
                  onTap: _setTab,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
