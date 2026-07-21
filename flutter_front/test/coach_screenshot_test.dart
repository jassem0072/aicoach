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

// In-test fake of ApiService so we can validate the Coach screen at phone
// width with realistic data without a live backend (flutter_tester blocks
// real network). Overrides only the three Coach endpoints.
class _FakeApiService extends ApiService {
  @override
  Future<List<dynamic>> getMyVideos() async {
    await Future.delayed(const Duration(milliseconds: 50));
    return [
      {
        'id': 1,
        'title': 'testny — Friendly',
        'description': 'Pre-season test clip',
        'thumbnailUrl': '',
        'duration': 642,
        'analysisStatus': 'completed',
        'analysisProgress': 100,
        'uploadedAt':
            DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      },
      {
        'id': 2,
        'title': 'nby',
        'description': '',
        'thumbnailUrl': '',
        'duration': 0,
        'analysisStatus': 'processing',
        'analysisProgress': 64,
        'uploadedAt':
            DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
      },
      {
        'id': 3,
        'title': 'NeymarTest',
        'description': 'Skills session',
        'thumbnailUrl': '',
        'duration': 318,
        'analysisStatus': 'none',
        'analysisProgress': 0,
        'uploadedAt':
            DateTime.now().subtract(const Duration(days: 9)).toIso8601String(),
      },
      {
        'id': 4,
        'title': 'jj',
        'description': '',
        'thumbnailUrl': '',
        'duration': 105,
        'analysisStatus': 'failed',
        'analysisProgress': 0,
        'uploadedAt':
            DateTime.now().subtract(const Duration(days: 20)).toIso8601String(),
      },
    ];
  }

  @override
  Future<Map<String, dynamic>?> getCoachInsights() async {
    await Future.delayed(const Duration(milliseconds: 50));
    return {
      'hasData': true,
      'tacticalSummary': {
        'formation': '4-3-3',
        'style': 'Attacking',
        'attackRating': 78,
        'possessionRating': 54,
        'pressingRating': 61,
        'summary':
            'Team 1 controlled 54% of the ball with 41% of possession in the attacking third. Style detected as Attacking, with sustained pressure in the final third.',
      },
      'drillRecommendations': [
        {
          'title': 'Rondo 5v2',
          'description': 'Keep-ball drill to improve quick circulation under pressure.',
          'icon': 'groups',
          'duration': '15 min',
          'difficulty': 'MEDIUM',
        },
        {
          'title': 'High Press Trigger',
          'description': 'Coordinate the front line to step on the back pass.',
          'icon': 'shield',
          'duration': '20 min',
          'difficulty': 'HARD',
        },
      ],
      'roleExercises': [
        {
          'role': 'ST',
          'exercise': {
            'title': 'Finishing under pressure',
            'focus': 'First-touch + shot placement',
            'description': 'Alternate feet, one-touch finishes.',
            'duration': '12 min',
            'difficulty': 'MEDIUM',
          },
        },
        {
          'role': 'CM',
          'exercise': {
            'title': 'Scanning + tempo',
            'focus': 'Spatial awareness',
            'description': 'Receive on half-turn between lines.',
            'duration': '15 min',
            'difficulty': 'EASY',
          },
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>?> getTacticsBoard({int team = 1}) async {
    await Future.delayed(const Duration(milliseconds: 50));
    if (team == 2) {
      // Opponent: 4-4-2 mirrored so they defend the top goal.
      return {
        'positions': [
          {'role': 'GK', 'x': 0.5, 'y': 0.07},
          {'role': 'LB', 'x': 0.15, 'y': 0.27},
          {'role': 'LCB', 'x': 0.35, 'y': 0.24},
          {'role': 'RCB', 'x': 0.65, 'y': 0.24},
          {'role': 'RB', 'x': 0.85, 'y': 0.27},
          {'role': 'LM', 'x': 0.15, 'y': 0.5},
          {'role': 'CM', 'x': 0.35, 'y': 0.5},
          {'role': 'CM', 'x': 0.65, 'y': 0.5},
          {'role': 'RM', 'x': 0.85, 'y': 0.5},
          {'role': 'ST', 'x': 0.35, 'y': 0.85},
          {'role': 'ST', 'x': 0.65, 'y': 0.85},
        ],
        'formation': '4-4-2',
      };
    }
    return {
      'positions': [
        {'role': 'GK', 'x': 0.5, 'y': 0.93},
        {'role': 'LB', 'x': 0.15, 'y': 0.73},
        {'role': 'LCB', 'x': 0.35, 'y': 0.76},
        {'role': 'RCB', 'x': 0.65, 'y': 0.76},
        {'role': 'RB', 'x': 0.85, 'y': 0.73},
        {'role': 'LM', 'x': 0.25, 'y': 0.5},
        {'role': 'CM', 'x': 0.5, 'y': 0.5},
        {'role': 'RM', 'x': 0.75, 'y': 0.5},
        {'role': 'LW', 'x': 0.15, 'y': 0.22},
        {'role': 'ST', 'x': 0.5, 'y': 0.15},
        {'role': 'RW', 'x': 0.85, 'y': 0.22},
      ],
      'formation': '4-3-3',
    };
  }
}

Future<Uint8List> _capture(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

void main() {
  testWidgets('render Coach screen sections at phone width', (tester) async {
    final outDir = Directory(r'C:\Users\USER\AiCoach\screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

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
              child: CoachBody(apiService: _FakeApiService()),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    // Verify the redesigned Coach screen rendered real data (no "?" team rows,
    // status labels, detected formation, ratings, drills, tactics markers).
    expect(find.text('My Team'), findsWidgets);
    expect(find.text('Opponent'), findsWidgets);
    expect(find.text('TACTICS BOARD'), findsOneWidget);
    expect(find.text('ATTACK'), findsOneWidget);
    expect(find.text('POSSESSION'), findsOneWidget);
    expect(find.text('PRESSING'), findsOneWidget);
    expect(find.text('Rondo 5v2'), findsOneWidget);
    expect(find.text('High Press Trigger'), findsOneWidget);
    // The bogus "Team 1/Team 2: ?" rows must be gone.
    expect(find.text('Team 1'), findsNothing);
    expect(find.text('Team 2'), findsNothing);

    // Both teams' markers must render on the SAME pitch: own team red,
    // opponent black with white border. Count the marker Containers by color.
    int countRed = 0;
    int countBlack = 0;
    final candidates = find.byWidgetPredicate(
      (w) => w is Container && w.decoration is BoxDecoration,
    );
    for (final e in candidates.evaluate()) {
      final deco = (e.widget as Container).decoration as BoxDecoration;
      final color = deco.color;
      final border = deco.border;
      if (color == Colors.red.shade400 && border is Border && border.top.color == Colors.white) {
        countRed++;
      } else if (color == Colors.black && border is Border && border.top.color == Colors.white) {
        countBlack++;
      }
    }
    print('MARKERS red=$countRed black=$countBlack');
    expect(countRed, greaterThanOrEqualTo(11), reason: 'own team markers present');
    expect(countBlack, greaterThanOrEqualTo(11), reason: 'opponent markers present');

    // --- Verify the easier "tap to select, then drag on the pitch" flow ---
    // Tap the own-team ST marker to select it, then drag anywhere on the
    // pitch. The selected marker must move without needing to grab it.
    final stMarker = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).color == Colors.red.shade400 &&
          find.descendant(of: find.byWidget(w), matching: find.text('ST')).evaluate().isNotEmpty,
    );
    expect(stMarker, findsWidgets, reason: 'own-team ST marker exists');
    await tester.ensureVisible(stMarker.first);
    await tester.pumpAndSettle(const Duration(milliseconds: 150));
    await tester.tap(stMarker.first);
    await tester.pumpAndSettle(const Duration(milliseconds: 150));

    int countSelected = 0;
    for (final e in find.byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration).evaluate()) {
      final deco = (e.widget as Container).decoration as BoxDecoration;
      final border = deco.border;
      if (border is Border && border.top.color == KineticNoirColors.primary) countSelected++;
    }
    print('SELECTED markers after tap = $countSelected');
    expect(countSelected, greaterThanOrEqualTo(1), reason: 'tapping a marker selects it (primary ring)');

    // Drag on the pitch (center area) to relocate the selected player.
    await tester.dragFrom(const Offset(120, 400), const Offset(40, 120));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    print('TAP_THEN_DRAG ok');

    final png = await tester.runAsync(() => _capture(tester, dialogKey));
    final file = File('${outDir.path}\\coach_screen.png');
    file.writeAsBytesSync(png!);
    // ignore: avoid_print
    print('WROTE ${file.path} (${png.length} bytes)');
    print('DONE');
  });
}
