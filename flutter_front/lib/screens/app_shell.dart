import 'dart:ui';
import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import 'dashboard_screen.dart';
import 'analysis_screen.dart';
import 'match_center_screen.dart';
import 'coach_screen.dart';
import 'profile_screen.dart';
import 'team_search_screen.dart';

/// AppShell is the single source of truth for navigation.
/// It owns the BottomNavigationBar and uses an IndexedStack to switch
/// between tabs without any Navigator.push/pop — 100% reliable on Flutter Web.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  void _onNavTap(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // IndexedStack keeps all screens alive and just shows the active one
          IndexedStack(
            index: _currentIndex,
            children: [
              DashboardBody(),
              AnalysisBody(),
              MatchCenterBody(),
              CoachBody(),
            ],
          ),
          // Shared app bar overlay on top of all screens
          _buildFixedAppBar(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onNavTap,
        backgroundColor: KineticNoirColors.surface,
        selectedItemColor: KineticNoirColors.primaryContainer,
        unselectedItemColor: KineticNoirColors.onSurfaceVariant,
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Hub',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_outlined),
            activeIcon: Icon(Icons.analytics),
            label: 'Analysis',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_soccer_outlined),
            activeIcon: Icon(Icons.sports_soccer),
            label: 'Match',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_outlined),
            activeIcon: Icon(Icons.sports),
            label: 'Coach',
          ),
        ],
      ),
    );
  }

  Widget _buildFixedAppBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: KineticNoirColors.surface.withOpacity(0.85),
              border: const Border(
                bottom: BorderSide(
                  color: KineticNoirColors.glassBorder,
                  width: 1,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: KineticNoirTheme.marginMobile,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: KineticNoirColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_circle,
                        color: KineticNoirColors.onPrimaryContainer,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'PITCH SENSE',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            letterSpacing: -0.5,
                          ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.search,
                    color: KineticNoirColors.onSurface,
                    size: 28,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TeamSearchScreen(),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(
                    Icons.account_circle_outlined,
                    color: KineticNoirColors.onSurface,
                    size: 28,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ProfileScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
