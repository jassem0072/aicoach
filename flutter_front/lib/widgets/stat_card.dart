import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import 'glass_card.dart';

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final double progress;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    this.progress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      topBorder: const BorderSide(
        color: KineticNoirColors.secondaryFixed,
        width: 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: KineticNoirColors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: KineticNoirColors.secondaryFixed,
                      fontSize: 32,
                    ),
              ),
              const SizedBox(width: 8),
              Text(
                unit,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: KineticNoirColors.secondaryFixed,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 4,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: KineticNoirColors.surfaceContainer,
              borderRadius: BorderRadius.zero,
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  color: KineticNoirColors.secondaryFixed,
                  borderRadius: BorderRadius.zero,
                  boxShadow: progress > 0.8
                      ? [
                          BoxShadow(
                            color: KineticNoirColors.secondaryFixed
                                .withOpacity(0.4),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
