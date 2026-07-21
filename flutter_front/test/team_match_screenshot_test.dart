import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_sense/screens/team_search_screen.dart';
import 'package:pitch_sense/screens/team_detail_screen.dart';
import 'package:pitch_sense/screens/match_detail_screen.dart';
import 'package:pitch_sense/services/api_service.dart';
import 'package:pitch_sense/config/colors.dart';

class _FakeApiService extends ApiService {
  @override
  Future<List<dynamic>> searchTeams(String query) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return [
      {'id': 33, 'name': 'Manchester United', 'country': 'England', 'logo': 'https://media.api-sports.io/football/teams/33.png'},
      {'id': 50, 'name': 'Manchester City', 'country': 'England', 'logo': 'https://media.api-sports.io/football/teams/50.png'},
    ];
  }

  @override
  Future<Map<String, dynamic>?> getTeam(int id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return {'id': id, 'name': 'Manchester United', 'country': 'England', 'logo': 'https://media.api-sports.io/football/teams/33.png'};
  }

  @override
  Future<List<dynamic>> getTeamSquad(int teamId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return [
      {'id': 1, 'name': 'A. Bayındır', 'number': 1, 'position': 'Goalkeeper', 'photo': 'https://media.api-sports.io/football/players/50132.png'},
      {'id': 2, 'name': 'Diogo Dalot', 'number': 2, 'position': 'Defender', 'photo': 'https://media.api-sports.io/football/players/886.png'},
      {'id': 3, 'name': 'B. Fernandes', 'number': 8, 'position': 'Midfielder', 'photo': ''},
      {'id': 4, 'name': 'R. Rashford', 'number': 10, 'position': 'Forward', 'photo': ''},
    ];
  }

  @override
  Future<Map<String, dynamic>?> getTeamFixtures(int teamId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return {
      'last': [
        {
          'fixture': {'id': 1374897, 'date': '2025-05-21T19:00:00+00:00', 'status': 'FT', 'venue': 'San Mamés Barria'},
          'teams': {
            'home': {'id': 47, 'name': 'Tottenham', 'logo': 'https://media.api-sports.io/football/teams/47.png'},
            'away': {'id': 33, 'name': 'Manchester United', 'logo': 'https://media.api-sports.io/football/teams/33.png'},
          },
          'goals': {'home': 1, 'away': 0},
          'league': {'name': 'UEFA Europa League'},
        },
      ],
      'next': [
        {
          'fixture': {'id': 1379999, 'date': '2025-08-16T19:00:00+00:00', 'status': 'NS', 'venue': 'Old Trafford'},
          'teams': {
            'home': {'id': 33, 'name': 'Manchester United', 'logo': 'https://media.api-sports.io/football/teams/33.png'},
            'away': {'id': 50, 'name': 'Manchester City', 'logo': 'https://media.api-sports.io/football/teams/50.png'},
          },
          'goals': {'home': null, 'away': null},
          'league': {'name': 'Premier League'},
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>?> getMatchDetail(int matchId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (matchId == 1374897) {
      return {
        'fixture': {'id': 1374897, 'date': '2025-05-21T19:00:00+00:00', 'status': {'short': 'FT', 'long': 'Match Finished'}, 'venue': {'name': 'San Mamés Barria'}},
        'teams': {
          'home': {'id': 47, 'name': 'Tottenham', 'logo': 'https://media.api-sports.io/football/teams/47.png'},
          'away': {'id': 33, 'name': 'Manchester United', 'logo': 'https://media.api-sports.io/football/teams/33.png'},
        },
        'goals': {'home': 1, 'away': 0},
        'league': {'name': 'UEFA Europa League'},
        'lineups': [
          {'team': {'name': 'Tottenham'}, 'formation': '4-3-3', 'startXI': [{'player': {'name': 'V. Vicario'}}], 'substitutes': []},
          {'team': {'name': 'Manchester United'}, 'formation': '4-2-3-1', 'startXI': [{'player': {'name': 'A. Bayındır'}}], 'substitutes': []},
        ],
        'events': [
          {'time': {'elapsed': 45}, 'type': 'GOAL', 'player': {'name': 'R. Kulusevski'}, 'assist': {'name': 'D. Solanke'}},
        ],
        'statistics': [
          {'type': 'Possession', 'home': '45%', 'away': '55%'},
          {'type': 'Shots on Goal', 'home': '4', 'away': '6'},
        ],
      };
    }
    return null;
  }

  @override
  Future<List<dynamic>> getFavorites() async {
    return [];
  }

  @override
  Future<Map<String, dynamic>?> addFavorite(Map<String, dynamic> favoriteData) async {
    return null;
  }

  @override
  Future<bool> removeFavorite(int teamId) async {
    return true;
  }
}

Future<Uint8List> _capture(WidgetTester tester, GlobalKey key) async {
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

void main() {
  testWidgets('Team Search screen renders search bar and results', (tester) async {
    final outDir = Directory(r'C:\Users\USER\AiCoach\screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    final key = GlobalKey();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844), devicePixelRatio: 2.0),
          child: RepaintBoundary(
            key: key,
            child: TeamSearchScreen(apiService: _FakeApiService()),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(find.text('SEARCH TEAMS'), findsOneWidget);
    expect(find.text('Type a team name to search'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Manchester');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Manchester United'), findsWidgets);
    expect(find.text('Manchester City'), findsWidgets);

    final png = await tester.runAsync(() => _capture(tester, key));
    if (png != null) {
      final file = File('${outDir.path}\\team_search.png');
      file.writeAsBytesSync(png);
      print('WROTE ${file.path} (${png.length} bytes)');
    }
  });

  testWidgets('Team Detail screen renders squad, last and next matches', (tester) async {
    final outDir = Directory(r'C:\Users\USER\AiCoach\screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    final key = GlobalKey();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844), devicePixelRatio: 2.0),
          child: RepaintBoundary(
            key: key,
            child: TeamDetailScreen(teamId: 33, apiService: _FakeApiService()),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle(const Duration(milliseconds: 1000));

    expect(find.text('MANCHESTER UNITED'), findsOneWidget);
    expect(find.text('SQUAD'), findsOneWidget);
    expect(find.text('LAST MATCHES'), findsOneWidget);
    expect(find.text('NEXT MATCH'), findsOneWidget);
    expect(find.text('A. Bayındır'), findsOneWidget);
    expect(find.text('Tottenham'), findsOneWidget);
    expect(find.text('UEFA Europa League'), findsOneWidget);

    final png = await tester.runAsync(() => _capture(tester, key));
    if (png != null) {
      final file = File('${outDir.path}\\team_detail.png');
      file.writeAsBytesSync(png);
      print('WROTE ${file.path} (${png.length} bytes)');
    }
  });

  testWidgets('Match Detail screen renders past match info', (tester) async {
    final outDir = Directory(r'C:\Users\USER\AiCoach\screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    final key = GlobalKey();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844), devicePixelRatio: 2.0),
          child: RepaintBoundary(
            key: key,
            child: MatchDetailScreen(matchId: 1374897, apiService: _FakeApiService()),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle(const Duration(milliseconds: 1000));

    expect(find.text('Tottenham vs Manchester United'), findsOneWidget);
    expect(find.text('LINEUPS'), findsOneWidget);
    expect(find.text('EVENTS'), findsOneWidget);
    expect(find.text('STATISTICS'), findsOneWidget);
    expect(find.text('Tottenham (4-3-3)'), findsOneWidget);
    expect(find.text('V. Vicario'), findsOneWidget);

    final png = await tester.runAsync(() => _capture(tester, key));
    if (png != null) {
      final file = File('${outDir.path}\\match_detail.png');
      file.writeAsBytesSync(png);
      print('WROTE ${file.path} (${png.length} bytes)');
    }
  });
}
