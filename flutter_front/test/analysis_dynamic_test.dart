import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_sense/screens/analysis_content.dart';
import 'package:pitch_sense/services/api_service.dart';
import 'package:pitch_sense/config/colors.dart';
import 'package:pitch_sense/widgets/glass_card.dart';

const double phoneW = 1100.0; // wide enough to avoid the pre-existing header overflow
const double phoneH = 2800.0;

// Real-shaped analysis result (mirrors the Python aggregator output).
final Map<String, dynamic> _fakeAnalysis = {
  'players': [
    {'id': 1, 'team': 1, 'speed_avg_kmh': 18.2, 'speed_max_kmh': 31.5, 'distance_m': 10240.0},
    {'id': 2, 'team': 1, 'speed_avg_kmh': 16.1, 'speed_max_kmh': 28.0, 'distance_m': 9800.0},
    {'id': 3, 'team': 2, 'speed_avg_kmh': 17.0, 'speed_max_kmh': 33.2, 'distance_m': 10100.0},
    {'id': 4, 'team': 2, 'speed_avg_kmh': 15.5, 'speed_max_kmh': 26.4, 'distance_m': 9100.0},
  ],
  'ballControl': {'team1': 58.0, 'team2': 42.0},
  'teamColors': {'team1': '#7b9264', 'team2': '#1f6fb2'},
  'teamStats': {
    'team1': {
      'possessionPct': 58.0,
      'avgSpeedKmh': 16.7,
      'totalDistanceM': 20180.0,
      'avgDistanceM': 10090.0,
      'highIntensityPct': 12.0,
    },
    'team2': {
      'possessionPct': 42.0,
      'avgSpeedKmh': 16.2,
      'totalDistanceM': 19200.0,
    },
  },
  'formations': {
    '1': [
      {'playerId': 1, 'x': 0.5, 'y': 0.9},
      {'playerId': 2, 'x': 0.3, 'y': 0.5},
    ],
    '2': [
      {'playerId': 3, 'x': 0.5, 'y': 0.1},
      {'playerId': 4, 'x': 0.7, 'y': 0.5},
    ],
  },
};

class _FakeApi extends ApiService {
  @override
  Future<List<dynamic>> getMyVideos() async {
    await Future.delayed(const Duration(milliseconds: 30));
    return [
      {
        'id': 101,
        'title': 'Demo Match',
        'analysisStatus': 'completed',
        'duration': 642,
        'uploadedAt': DateTime.now().toIso8601String(),
      },
    ];
  }

  @override
  Future<Map<String, dynamic>?> getVideoAnalysis(int videoId) async {
    await Future.delayed(const Duration(milliseconds: 30));
    return _fakeAnalysis;
  }

  @override
  Future<Map<String, dynamic>?> getAnalysisStatus(int videoId) async {
    await Future.delayed(const Duration(milliseconds: 30));
    return {
      'status': 'completed',
      'progress': 100,
      'message': 'Done',
      'result': _fakeAnalysis,
    };
  }

  @override
  String rawVideoStreamUrl(int videoId) => 'http://localhost:3000/videos/$videoId/stream';

  @override
  Future<String?> get authServiceToken => Future.value('fake-token');
}

Widget _player(BuildContext c, int? id, String? url, bool isAnalyzed) => AspectRatio(
      aspectRatio: 16 / 9,
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: Center(
          child: Text('PLAYER $id',
              style: const TextStyle(color: KineticNoirColors.onSurfaceVariant)),
        ),
      ),
    );

Future<Uint8List> _capture(GlobalKey key) async {
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 1.0);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

void main() {
  testWidgets('Analyze tab is dynamic: lists videos, shows metrics/heatmap/AI from real data',
      (tester) async {
    final outDir = Directory(r'C:\Users\USER\AiCoach\screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    final key = GlobalKey();

    tester.view.physicalSize = const Size(phoneW, phoneH);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(phoneW, phoneH), devicePixelRatio: 1.0),
          child: Scaffold(
            backgroundColor: KineticNoirColors.background,
            body: RepaintBoundary(
              key: key,
              child: AnalysisContent(
                apiService: _FakeApi(),
                videoPlayerBuilder: _player,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    // Video list present.
    expect(find.text('MY VIDEOS'), findsOneWidget);
    expect(find.text('Demo Match'), findsOneWidget);
    // Upload + Analyze buttons present.
    expect(find.text('UPLOAD'), findsOneWidget);
    expect(find.text('ANALYZE'), findsOneWidget);
    // Dynamic sections from real data.
    expect(find.text('TOP SPEED'), findsOneWidget);
    expect(find.text('POSSESSION'), findsOneWidget);
    expect(find.text("Coach's AI Recommendation"), findsOneWidget);
    expect(find.text('SPEED HEATMAP (MAX SPEED)'), findsOneWidget);
    expect(find.text('PLAYER TOP SPEEDS (km/h)'), findsOneWidget);
    // Real top speed value (max speedMax = 33.2).
    expect(find.text('33.2'), findsOneWidget);

    final png = await tester.runAsync(() => _capture(key));
    final file = File('${outDir.path}\\analysis_dynamic.png');
    file.writeAsBytesSync(png!);
    // ignore: avoid_print
    print('WROTE ${file.path} (${png.length} bytes)');
    print('ANALYSIS_DYNAMIC ok');
  });
}
