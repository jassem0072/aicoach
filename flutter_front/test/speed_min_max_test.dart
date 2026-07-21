import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Speed min/max computation matches chart logic', () {
    final players = [
      {'speed_max_kmh': 41.29},
      {'speed_max_kmh': 16.89},
      {'speed_max_kmh': 33.87},
      {'speed_max_kmh': 13.15},
      {'speed_max_kmh': 41.02},
    ];

    final speeds = players
        .map((p) => (p['speed_max_kmh'] as num? ?? 0).toDouble())
        .toList();
    final maxSpeed = speeds.fold<double>(0, (a, b) => b > a ? b : a);
    final minSpeed =
        speeds.fold<double>(double.infinity, (a, b) => b < a ? b : a);

    expect(minSpeed, closeTo(13.15, 0.01));
    expect(maxSpeed, closeTo(41.29, 0.01));
    expect(minSpeed.toStringAsFixed(1), '13.2');
    expect(maxSpeed.toStringAsFixed(1), '41.3');
  });

  test('Handles empty players list', () {
    final players = <Map<String, dynamic>>[];

    final speeds = players
        .map((p) => (p['speed_max_kmh'] as num? ?? 0).toDouble())
        .toList();
    final maxSpeed = speeds.fold<double>(0, (a, b) => b > a ? b : a);
    final minSpeed = speeds.fold<double>(double.infinity, (a, b) => b < a ? b : a);

    expect(speeds, isEmpty);
    expect(maxSpeed, 0);
    expect(minSpeed, double.infinity);
  });

  test('Handles single player', () {
    final players = [
      {'speed_max_kmh': 25.5},
    ];

    final speeds = players
        .map((p) => (p['speed_max_kmh'] as num? ?? 0).toDouble())
        .toList();
    final maxSpeed = speeds.fold<double>(0, (a, b) => b > a ? b : a);
    final minSpeed =
        speeds.fold<double>(double.infinity, (a, b) => b < a ? b : a);

    expect(minSpeed, 25.5);
    expect(maxSpeed, 25.5);
  });
}
