import 'dart:ui';
import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KineticNoirColors.surface.withOpacity(0.9),
        border: const Border(
          top: BorderSide(
            color: KineticNoirColors.glassBorder,
            width: 1,
          ),
        ),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
          child: SafeArea(
            child: SizedBox(
              height: 72,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(0, Icons.dashboard_outlined, 'Hub'),
                  _buildNavItem(1, Icons.analytics_outlined, 'Analysis'),
                  _buildNavItem(2, Icons.sports_soccer_outlined, 'Match'),
                  _buildNavItem(3, Icons.sports_outlined, 'Coach'),
                  _buildNavItem(4, Icons.newspaper_outlined, 'News'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isActive = currentIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        print('Navigation tapped: $index - $label');
        onTap(index);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? KineticNoirColors.primaryContainer.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.zero,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive
                  ? KineticNoirColors.primaryContainer
                  : KineticNoirColors.onSurfaceVariant,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: isActive
                    ? KineticNoirColors.primaryContainer
                    : KineticNoirColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
