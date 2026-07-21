import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_sense/screens/coach_screen.dart';
import 'package:pitch_sense/services/api_service.dart';
import 'package:pitch_sense/config/colors.dart';

// Phone viewport used for every capture (real device, not desktop).
const double phoneW = 390.0;
const double phoneH = 844.0;

List _hm(double seed, int focus0, int focus1) {
  final grid = <List<double>>[];
  var s = seed;
  double rnd() {
    s = (s * 9301 + 49297) % 233280;
    return s / 233280;
  }

  for (int r = 0; r < 120; r++) {
    final row = <double>[];
    for (int c = 0; c < 40; c++) {
      double v = 0;
      for (final fc in [focus0, focus1]) {
        final d = (c - fc).abs() + (r - 60).abs() * 0.3;
        if (d * d < 2 * 9 * 9) {
          v += 1.0 * (rnd() * 0.2 + 0.8) * (1 - (d * d) / (2 * 9 * 9)).clamp(0.0, 1.0);
        }
      }
      v += rnd() * 0.15;
      row.add(double.parse(v.toStringAsFixed(3)));
    }
    grid.add(row);
  }
  return grid;
}

Map<String, dynamic> _buildAnalysis() {
  final t1hm = _hm(7, 10, 30);
  final t2hm = _hm(21, 30, 8);

  Map<String, dynamic> team(int n, double poss, double speed, double dist,
      double hi, double comp, double w, double d, double ppda, double dbd, double hp,
      List heat) {
    return {
      'possessionPct': poss,
      'avgSpeedKmh': speed,
      'totalDistanceM': dist,
      'avgDistanceM': dist / 11,
      'highIntensityPct': hi,
      'compactnessM': comp,
      'widthM': w,
      'depthM': d,
      'zones': {
        'defensive': n == 1 ? 20 : 55,
        'middle': n == 1 ? 50 : 35,
        'attacking': n == 1 ? 30 : 10,
      },
      'heatmap': heat,
      'pressing': {
        'ppdaProxy': ppda,
        'avgDefenderBallDistM': dbd,
        'highPressPct': hp,
      },
    };
  }

  return {
    'ballControl': {'team1': 16.2, 'team2': 83.8},
    'teamColors': {'team1': '#E61919', 'team2': '#2563EB'},
    'heatmapTeam1': t1hm,
    'heatmapTeam2': t2hm,
    'teamStats': {
      'team1': team(1, 16.2, 5.4, 274.9, 18.3, 28.5, 23.3, 41.2, 8.2, 12.3, 22.1, t1hm),
      'team2': team(2, 83.8, 6.1, 312.4, 21.7, 31.2, 25.8, 44.6, 11.4, 16.7, 14.5, t2hm),
    },
    'players': [
      {'team': 1, 'id': 1, 'speed_avg_kmh': 5.4, 'distance_m': 274.9, 'speed_max_kmh': 9.1},
      {'team': 2, 'id': 2, 'speed_avg_kmh': 6.1, 'distance_m': 312.4, 'speed_max_kmh': 9.8},
    ],
    'summary': {'matchTitle': 'Test Match', 'weather': 'Clear'},
  };
}

Future<Uint8List> _capture(WidgetTester tester, GlobalKey key) async {
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

void main() {
  testWidgets('render AnalysisResultsDialog tabs at phone width', (tester) async {
    final analysis = _buildAnalysis();
    final dialogKey = GlobalKey();

    tester.view.physicalSize = const Size(phoneW * 2, phoneH * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(phoneW, phoneH), devicePixelRatio: 2.0),
          child: Scaffold(
            backgroundColor: KineticNoirColors.background,
            body: RepaintBoundary(
              key: dialogKey,
              child: AnalysisResultsDialog(
                video: {'title': 'testny — Friendly'},
                analysis: analysis,
                apiService: ApiService(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final outDir = Directory(r'C:\Users\USER\AiCoach\screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    final names = ['SUMMARY', 'TEAM STATS', 'HEATMAPS', 'PLAYERS'];
    for (int i = 0; i < 4; i++) {
      await tester.tap(find.text(names[i].toUpperCase()));
      await tester.pump(const Duration(milliseconds: 300));
      final png = await tester.runAsync(() => _capture(tester, dialogKey));
      final file = File('${outDir.path}\\tab_${names[i]}.png');
      file.writeAsBytesSync(png!);
      // ignore: avoid_print
      print('WROTE ${file.path} (${png.length} bytes)');
    }
    // ignore: avoid_print
    print('DONE');
  });

  testWidgets('wide layout renders TEAM 1 + TEAM 2 side by side', (tester) async {
    final analysis = _buildAnalysis();
    final dialogKey = GlobalKey();
    const wW = 1024.0;
    const wH = 768.0;
    tester.view.physicalSize = const Size(wW * 2, wH * 2);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(wW, wH), devicePixelRatio: 2.0),
        child: Scaffold(
          backgroundColor: KineticNoirColors.background,
          body: RepaintBoundary(
            key: dialogKey,
            child: AnalysisResultsDialog(
              video: {'title': 'testny — Friendly'},
              analysis: analysis,
              apiService: ApiService(),
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('TEAM STATS'));
    await tester.pump(const Duration(milliseconds: 300));
    final png = await tester.runAsync(() => _capture(tester, dialogKey));
    final outDir = Directory(r'C:\Users\USER\AiCoach\screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    final file = File('${outDir.path}\\wide_teamstats.png');
    file.writeAsBytesSync(png!);
    final t1 = find.text('TEAM 1').evaluate().length;
    final t2 = find.text('TEAM 2').evaluate().length;
    // ignore: avoid_print
    print('WIDE teamstats WROTE ${file.path} TEAM1=$t1 TEAM2=$t2');
  });
}
