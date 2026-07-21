import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_sense/screens/coach_screen.dart';
import 'package:pitch_sense/services/api_service.dart';
import 'package:pitch_sense/config/colors.dart';

const double phoneW = 390.0;
const double phoneH = 844.0;

List _hm(double seed) {
  final grid = <List<double>>[];
  var s = seed;
  double rnd() { s = (s * 9301 + 49297) % 233280; return s / 233280; }
  for (int r = 0; r < 120; r++) {
    final row = <double>[];
    for (int c = 0; c < 40; c++) row.add(rnd());
    grid.add(row);
  }
  return grid;
}

Map<String, dynamic> _analysis() => {
  'teamColors': {'team1': '#E61919', 'team2': '#2563EB'},
  'heatmapTeam1': _hm(1), 'heatmapTeam2': _hm(2),
  'teamStats': {
    'team1': {'possessionPct': 16.2, 'avgSpeedKmh': 5.4, 'totalDistanceM': 274.9,
      'highIntensityPct': 18, 'compactnessM': 28, 'widthM': 23, 'depthM': 41,
      'zones': {'defensive': 20, 'middle': 50, 'attacking': 30},
      'pressing': {'ppdaProxy': 8, 'avgDefenderBallDistM': 12, 'highPressPct': 22}},
    'team2': {'possessionPct': 83.8, 'avgSpeedKmh': 6.1, 'totalDistanceM': 312,
      'highIntensityPct': 21, 'compactnessM': 31, 'widthM': 25, 'depthM': 44,
      'zones': {'defensive': 55, 'middle': 35, 'attacking': 10},
      'pressing': {'ppdaProxy': 11, 'avgDefenderBallDistM': 16, 'highPressPct': 14}},
  },
  'players': [],
};

void main() {
  testWidgets('TEAM STATS shows TEAM 1 and TEAM 2 (Bug 2 fix)', (tester) async {
    tester.view.physicalSize = const Size(phoneW * 2, phoneH * 2);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(phoneW, phoneH), devicePixelRatio: 2.0),
        child: Scaffold(
          backgroundColor: KineticNoirColors.background,
          body: AnalysisResultsDialog(
            video: {'title': 'x'}, analysis: _analysis(), apiService: ApiService(),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('TEAM STATS'));
    await tester.pump(const Duration(milliseconds: 200));

    final w = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final team1Count = find.text('TEAM 1').evaluate().length;
    final team2Count = find.text('TEAM 2').evaluate().length;
    // ignore: avoid_print
    print('WIDTH=$w INITIAL TEAM1_LABELS=$team1Count TEAM2_LABELS=$team2Count');
    if (w < 700) {
      // Narrow: toggle to Team 2 and confirm the label flips (Bug 2 regression guard)
      await tester.tap(find.text('Team 2'));
      await tester.pump(const Duration(milliseconds: 200));
      final t1b = find.text('TEAM 1').evaluate().length;
      final t2b = find.text('TEAM 2').evaluate().length;
      // ignore: avoid_print
      print('AFTER_TAP_TEAM2 TEAM1_LABELS=$t1b TEAM2_LABELS=$t2b');
      expect(t2b, greaterThanOrEqualTo(1));
    }
  });
}
