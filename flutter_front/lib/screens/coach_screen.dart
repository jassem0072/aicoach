import 'dart:async';
import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/heatmap_widget.dart';
import '../widgets/analysis_widgets.dart';
import '../services/api_service.dart';

/// CoachBody — pure content widget with no navigation logic.
/// Navigation is handled entirely by AppShell.
class CoachBody extends StatefulWidget {
  final ApiService? apiService;

  const CoachBody({super.key, this.apiService});

  @override
  State<CoachBody> createState() => _CoachBodyState();
}

class _CoachBodyState extends State<CoachBody> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  Map<String, dynamic>? _insights;
  bool _isLoadingInsights = false;
  String? _insightsError;
  List<dynamic> _savedSchedule = [];
  bool _isEditingSchedule = false;
  bool _isSavingSchedule = false;
  bool _isAddingSchedule = false;
  List<Map<String, dynamic>> _tacticsPositions = [];
  String? _savedTacticsFormation;
  String? _detectedFormation;
  bool _isTacticsBoardLoaded = false;
  Timer? _tacticsSaveTimer;
  List<Map<String, dynamic>> _enemyTacticsPositions = [];
  String? _enemyFormation;
  bool _isEnemyTacticsBoardLoaded = false;
  Timer? _enemyTacticsSaveTimer;

  static const Map<String, List<String>> _formationRoleSlots = {
    '4-3-3': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'RM', 'LW', 'ST', 'RW'],
    '4-4-2': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'CM', 'RM', 'ST', 'ST'],
    '3-5-2': ['GK', 'LCB', 'CB', 'RCB', 'LWB', 'CM', 'CM', 'RWB', 'LM', 'RM', 'ST', 'ST'],
    '4-2-3-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'CDM', 'CDM', 'LM', 'CAM', 'RM', 'ST'],
    '4-5-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'CM', 'RM', 'LW', 'ST'],
    '5-3-2': ['GK', 'LWB', 'LCB', 'CB', 'RCB', 'RWB', 'CM', 'CM', 'CM', 'ST', 'ST'],
    '4-1-4-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'CDM', 'LM', 'CM', 'CM', 'RM', 'ST'],
    '4-4-1-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'CM', 'RM', 'CAM', 'ST'],
    '3-4-3': ['GK', 'LCB', 'CB', 'RCB', 'LWB', 'CM', 'CM', 'RWB', 'LW', 'ST', 'RW'],
    '5-4-1': ['GK', 'LWB', 'LCB', 'CB', 'RCB', 'RWB', 'LM', 'CM', 'CM', 'RM', 'ST'],
    '3-4-1-2': ['GK', 'LCB', 'CB', 'RCB', 'LWB', 'CM', 'CM', 'RWB', 'CAM', 'ST', 'ST'],
    '4-3-1-2': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'CM', 'CM', 'CM', 'CAM', 'ST', 'ST'],
  };

  static const Map<String, List<Map<String, dynamic>>> _formationDefaultPositions = {
    '4-3-3': [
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
    '4-4-2': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.35, 'y': 0.76},
      {'role': 'RCB', 'x': 0.65, 'y': 0.76},
      {'role': 'RB', 'x': 0.85, 'y': 0.73},
      {'role': 'LM', 'x': 0.15, 'y': 0.5},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.65, 'y': 0.5},
      {'role': 'RM', 'x': 0.85, 'y': 0.5},
      {'role': 'ST', 'x': 0.35, 'y': 0.15},
      {'role': 'ST', 'x': 0.65, 'y': 0.15},
    ],
    '3-5-2': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LCB', 'x': 0.25, 'y': 0.76},
      {'role': 'CB', 'x': 0.5, 'y': 0.76},
      {'role': 'RCB', 'x': 0.75, 'y': 0.76},
      {'role': 'LWB', 'x': 0.15, 'y': 0.55},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.65, 'y': 0.5},
      {'role': 'RWB', 'x': 0.85, 'y': 0.55},
      {'role': 'LM', 'x': 0.15, 'y': 0.25},
      {'role': 'RM', 'x': 0.85, 'y': 0.25},
      {'role': 'ST', 'x': 0.35, 'y': 0.15},
      {'role': 'ST', 'x': 0.65, 'y': 0.15},
    ],
    '4-2-3-1': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.35, 'y': 0.76},
      {'role': 'RCB', 'x': 0.65, 'y': 0.76},
      {'role': 'RB', 'x': 0.85, 'y': 0.73},
      {'role': 'CDM', 'x': 0.35, 'y': 0.6},
      {'role': 'CDM', 'x': 0.65, 'y': 0.6},
      {'role': 'LM', 'x': 0.15, 'y': 0.4},
      {'role': 'CAM', 'x': 0.5, 'y': 0.4},
      {'role': 'RM', 'x': 0.85, 'y': 0.4},
      {'role': 'ST', 'x': 0.5, 'y': 0.15},
    ],
    '4-5-1': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.35, 'y': 0.76},
      {'role': 'RCB', 'x': 0.65, 'y': 0.76},
      {'role': 'RB', 'x': 0.85, 'y': 0.73},
      {'role': 'LM', 'x': 0.15, 'y': 0.5},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.5, 'y': 0.5},
      {'role': 'RM', 'x': 0.85, 'y': 0.5},
      {'role': 'LW', 'x': 0.15, 'y': 0.22},
      {'role': 'ST', 'x': 0.5, 'y': 0.15},
    ],
    '5-3-2': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LWB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.3, 'y': 0.76},
      {'role': 'CB', 'x': 0.5, 'y': 0.76},
      {'role': 'RCB', 'x': 0.7, 'y': 0.76},
      {'role': 'RWB', 'x': 0.85, 'y': 0.73},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.5, 'y': 0.5},
      {'role': 'CM', 'x': 0.65, 'y': 0.5},
      {'role': 'ST', 'x': 0.35, 'y': 0.15},
      {'role': 'ST', 'x': 0.65, 'y': 0.15},
    ],
    '4-1-4-1': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.35, 'y': 0.76},
      {'role': 'RCB', 'x': 0.65, 'y': 0.76},
      {'role': 'RB', 'x': 0.85, 'y': 0.73},
      {'role': 'CDM', 'x': 0.5, 'y': 0.62},
      {'role': 'LM', 'x': 0.15, 'y': 0.48},
      {'role': 'CM', 'x': 0.35, 'y': 0.48},
      {'role': 'CM', 'x': 0.65, 'y': 0.48},
      {'role': 'RM', 'x': 0.85, 'y': 0.48},
      {'role': 'ST', 'x': 0.5, 'y': 0.18},
    ],
    '4-4-1-1': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.35, 'y': 0.76},
      {'role': 'RCB', 'x': 0.65, 'y': 0.76},
      {'role': 'RB', 'x': 0.85, 'y': 0.73},
      {'role': 'LM', 'x': 0.15, 'y': 0.5},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.65, 'y': 0.5},
      {'role': 'RM', 'x': 0.85, 'y': 0.5},
      {'role': 'CAM', 'x': 0.5, 'y': 0.35},
      {'role': 'ST', 'x': 0.5, 'y': 0.18},
    ],
    '3-4-3': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LCB', 'x': 0.25, 'y': 0.76},
      {'role': 'CB', 'x': 0.5, 'y': 0.76},
      {'role': 'RCB', 'x': 0.75, 'y': 0.76},
      {'role': 'LWB', 'x': 0.15, 'y': 0.58},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.65, 'y': 0.5},
      {'role': 'RWB', 'x': 0.85, 'y': 0.58},
      {'role': 'LW', 'x': 0.25, 'y': 0.22},
      {'role': 'ST', 'x': 0.5, 'y': 0.15},
      {'role': 'RW', 'x': 0.75, 'y': 0.22},
    ],
    '5-4-1': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LWB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.3, 'y': 0.76},
      {'role': 'CB', 'x': 0.5, 'y': 0.76},
      {'role': 'RCB', 'x': 0.7, 'y': 0.76},
      {'role': 'RWB', 'x': 0.85, 'y': 0.73},
      {'role': 'LM', 'x': 0.15, 'y': 0.5},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.65, 'y': 0.5},
      {'role': 'RM', 'x': 0.85, 'y': 0.5},
      {'role': 'ST', 'x': 0.5, 'y': 0.18},
    ],
    '3-4-1-2': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LCB', 'x': 0.25, 'y': 0.76},
      {'role': 'CB', 'x': 0.5, 'y': 0.76},
      {'role': 'RCB', 'x': 0.75, 'y': 0.76},
      {'role': 'LWB', 'x': 0.15, 'y': 0.58},
      {'role': 'CM', 'x': 0.35, 'y': 0.5},
      {'role': 'CM', 'x': 0.65, 'y': 0.5},
      {'role': 'RWB', 'x': 0.85, 'y': 0.58},
      {'role': 'CAM', 'x': 0.5, 'y': 0.35},
      {'role': 'ST', 'x': 0.35, 'y': 0.18},
      {'role': 'ST', 'x': 0.65, 'y': 0.18},
    ],
    '4-3-1-2': [
      {'role': 'GK', 'x': 0.5, 'y': 0.93},
      {'role': 'LB', 'x': 0.15, 'y': 0.73},
      {'role': 'LCB', 'x': 0.35, 'y': 0.76},
      {'role': 'RCB', 'x': 0.65, 'y': 0.76},
      {'role': 'RB', 'x': 0.85, 'y': 0.73},
      {'role': 'CM', 'x': 0.25, 'y': 0.55},
      {'role': 'CM', 'x': 0.5, 'y': 0.55},
      {'role': 'CM', 'x': 0.75, 'y': 0.55},
      {'role': 'CAM', 'x': 0.5, 'y': 0.35},
      {'role': 'ST', 'x': 0.35, 'y': 0.18},
      {'role': 'ST', 'x': 0.65, 'y': 0.18},
    ],
  };

  // Mirror a formation's default positions vertically so the opponent team
  // faces the opposite goal (their GK near the top, forwards facing down).
  static List<Map<String, dynamic>> _mirrorPositions(List<Map<String, dynamic>> positions) {
    return positions.map((p) {
      return <String, dynamic>{
        'role': p['role'],
        'x': p['x'],
        'y': 1.0 - (p['y'] as num).toDouble(),
      };
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    // Load all three in parallel — schedule and tactics board must always
    // render even if the AI-insights endpoint returns an error.
    _loadInsights();
    _loadTacticsBoard();
    _loadSavedSchedule();
  }

  @override
  void dispose() {
    _tacticsSaveTimer?.cancel();
    _enemyTacticsSaveTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadInsights() async {
    setState(() {
      _isLoadingInsights = true;
      _insightsError = null;
    });

    try {
      final insights = await _apiService.getCoachInsights();
      if (mounted) {
        setState(() {
          _insights = insights;
          _isLoadingInsights = false;
        });
      }
      _handleFormationChange();
    } catch (e) {
      print('Error loading insights: $e');
      if (mounted) {
        setState(() {
          _insightsError = e.toString();
          _isLoadingInsights = false;
        });
      }
    }
  }

  Future<void> _loadSavedSchedule() async {
    try {
      final schedule = await _apiService.getTrainingSchedule();
      if (mounted) {
        setState(() {
          _savedSchedule = schedule;
        });
      }
    } catch (e) {
      print('Error loading schedule: $e');
    }
  }

  void _handleFormationChange() {
    final detectedFormation = _insights?['tacticalSummary']?['formation']?.toString();
    if (detectedFormation == null) return;

    final formationChanged = _detectedFormation != null && _detectedFormation != detectedFormation;
    final hasSavedPositions = _tacticsPositions.isNotEmpty;

    if (formationChanged && hasSavedPositions) {
      final defaults = _formationDefaultPositions[detectedFormation] ?? _formationDefaultPositions['4-3-3']!;
      setState(() {
        _detectedFormation = detectedFormation;
        _tacticsPositions = defaults.map((p) => Map<String, dynamic>.from(p)).toList();
        _isTacticsBoardLoaded = true;
      });
      _debouncedSaveTacticsBoard(detectedFormation);
    } else if (_detectedFormation != detectedFormation) {
      setState(() {
        _detectedFormation = detectedFormation;
      });
    }
  }

  Future<void> _loadTacticsBoard() async {
    try {
      final board = await _apiService.getTacticsBoard(team: 1);
      final enemyBoard = await _apiService.getTacticsBoard(team: 2);
      final detectedFormation = _insights?['tacticalSummary']?['formation']?.toString() ?? '4-3-3';
      final sanitizedDetected = _formationDefaultPositions.containsKey(detectedFormation)
          ? detectedFormation
          : '4-3-3';
      final defaultPositions = _formationDefaultPositions[sanitizedDetected] ?? _formationDefaultPositions['4-3-3']!;

      if (board != null && mounted) {
        final positions = board['positions'] as List<dynamic>?;
        final formation = board['formation'] as String?;
        final sanitizedFormation = formation != null && _formationDefaultPositions.containsKey(formation)
            ? formation
            : sanitizedDetected;

        if (positions != null && positions.isNotEmpty) {
          setState(() {
            _tacticsPositions = positions.map((p) => Map<String, dynamic>.from(p as Map)).toList();
            _savedTacticsFormation = sanitizedFormation;
            _detectedFormation = sanitizedFormation;
            _isTacticsBoardLoaded = true;
          });
        } else {
          setState(() {
            _tacticsPositions = defaultPositions.map((p) => Map<String, dynamic>.from(p)).toList();
            _savedTacticsFormation = sanitizedDetected;
            _detectedFormation = sanitizedDetected;
            _isTacticsBoardLoaded = true;
          });
        }
      } else {
        setState(() {
          _tacticsPositions = defaultPositions.map((p) => Map<String, dynamic>.from(p)).toList();
          _savedTacticsFormation = sanitizedDetected;
          _detectedFormation = sanitizedDetected;
          _isTacticsBoardLoaded = true;
        });
      }

      final enemyDefaultPositions = _mirrorPositions(_formationDefaultPositions['4-3-3']!);
      if (enemyBoard != null && mounted) {
        final enemyPositions = enemyBoard['positions'] as List<dynamic>?;
        final enemyFormation = enemyBoard['formation'] as String?;
        final sanitizedEnemyFormation = enemyFormation != null && _formationDefaultPositions.containsKey(enemyFormation)
            ? enemyFormation
            : '4-3-3';
        if (enemyPositions != null && enemyPositions.isNotEmpty) {
          setState(() {
            _enemyTacticsPositions = enemyPositions.map((p) => Map<String, dynamic>.from(p as Map)).toList();
            _enemyFormation = sanitizedEnemyFormation;
            _isEnemyTacticsBoardLoaded = true;
          });
        } else {
          setState(() {
            _enemyTacticsPositions = enemyDefaultPositions.map((p) => Map<String, dynamic>.from(p)).toList();
            _enemyFormation = '4-3-3';
            _isEnemyTacticsBoardLoaded = true;
          });
        }
      } else {
        setState(() {
          _enemyTacticsPositions = enemyDefaultPositions.map((p) => Map<String, dynamic>.from(p)).toList();
          _enemyFormation = '4-3-3';
          _isEnemyTacticsBoardLoaded = true;
        });
      }
    } catch (e) {
      print('Error loading tactics board: $e');
      final detectedFormation = _insights?['tacticalSummary']?['formation']?.toString() ?? '4-3-3';
      final sanitizedDetected = _formationDefaultPositions.containsKey(detectedFormation)
          ? detectedFormation
          : '4-3-3';
      final defaultPositions = _formationDefaultPositions[sanitizedDetected] ?? _formationDefaultPositions['4-3-3']!;
      if (mounted) {
        setState(() {
          _tacticsPositions = defaultPositions.map((p) => Map<String, dynamic>.from(p)).toList();
          _savedTacticsFormation = sanitizedDetected;
          _detectedFormation = sanitizedDetected;
          _isTacticsBoardLoaded = true;
          _enemyTacticsPositions = _mirrorPositions(_formationDefaultPositions['4-3-3']!);
          _enemyFormation = '4-3-3';
          _isEnemyTacticsBoardLoaded = true;
        });
      }
    }
  }

  void _debouncedSaveTacticsBoard(String? formation, {int team = 1}) {
    final timer = team == 1 ? _tacticsSaveTimer : _enemyTacticsSaveTimer;
    timer?.cancel();
    final newTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        _saveTacticsBoard(formation, team: team);
      }
    });
    if (team == 1) {
      _tacticsSaveTimer = newTimer;
    } else {
      _enemyTacticsSaveTimer = newTimer;
    }
  }

  Future<void> _saveTacticsBoard(String? formation, {int team = 1}) async {
    try {
      if (team == 1) {
        await _apiService.saveTacticsBoard(_tacticsPositions, formation ?? _detectedFormation, team: 1);
      } else {
        await _apiService.saveTacticsBoard(_enemyTacticsPositions, formation ?? _enemyFormation, team: 2);
      }
    } catch (e) {
      print('Error saving tactics board: $e');
    }
  }

  Future<void> _resetTacticsBoard({int team = 1}) async {
    final formation = team == 1
        ? (_detectedFormation ?? '4-3-3')
        : (_enemyFormation ?? '4-3-3');
    final defaults = _formationDefaultPositions[formation] ?? _formationDefaultPositions['4-3-3']!;
    final resolvedDefaults = team == 1
        ? defaults.map((p) => Map<String, dynamic>.from(p)).toList()
        : _mirrorPositions(defaults);

    setState(() {
      if (team == 1) {
        _tacticsPositions = List<Map<String, dynamic>>.from(resolvedDefaults);
      } else {
        _enemyTacticsPositions = List<Map<String, dynamic>>.from(resolvedDefaults);
      }
    });

    try {
      await _apiService.resetTacticsBoard(
        team == 1 ? _tacticsPositions : _enemyTacticsPositions,
        formation,
        team: team,
      );
    } catch (e) {
      print('Error resetting tactics board: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // Top inset clears the fixed 64px app-bar overlay drawn by AppShell on
      // top of every tab (other tabs use top: 80 for the same reason). Without
      // it the MATCH VIDEOS / UPLOAD row slides under the header.
      padding: const EdgeInsets.fromLTRB(24, 88, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTacticsBoard(),
          const SizedBox(height: 24),
          _buildInsightsSection(),
          const SizedBox(height: 24),
          _buildAIDrillRecommendations(),
          const SizedBox(height: 24),
          _buildTrainingSchedule(),
          const SizedBox(height: 24),
          _buildRoleSlotExercises(),
        ],
      ),
    );
  }

  // Truthful empty state for insight sections (drills / role exercises) that
  // depend on an analyzed video. Differentiates "no video analyzed yet" from
  // "analyzed, but the AI returned nothing for this match" — never a fake
  // "available yet" placeholder that implies data is coming.
  Widget _emptyInsightNote(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: Colors.white54),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white54,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.insights, color: KineticNoirColors.primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'COACH INSIGHTS',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: KineticNoirColors.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoadingInsights)
            const Center(child: CircularProgressIndicator())
          else if (_insightsError != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: KineticNoirColors.errorContainer.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: KineticNoirColors.errorContainer.withValues(alpha: 0.3)),
              ),
              child: const Text(
                'Unable to load insights right now. Please try again later.',
                style: TextStyle(color: KineticNoirColors.onSurfaceVariant, fontSize: 13),
              ),
            )
          else if (_insights == null || _insights?['hasData'] == false)
            Text(
              _insights?['message']?.toString() ??
                  'No insights available yet. Upload and analyze a match video to unlock AI coaching insights.',
              style: const TextStyle(color: KineticNoirColors.onSurfaceVariant),
            )
          else
            _buildInsightsContent(),
        ],
      ),
    );
  }

  Widget _buildInsightsContent() {
    final tacticalSummary = _insights?['tacticalSummary'] as Map<String, dynamic>?;
    final formation = tacticalSummary?['formation']?.toString() ?? 'Unknown';
    final style = tacticalSummary?['style']?.toString() ?? '—';
    final attack = _asInt(tacticalSummary?['attackRating']);
    final possession = _asInt(tacticalSummary?['possessionRating']);
    final pressing = _asInt(tacticalSummary?['pressingRating']);
    final summary = tacticalSummary?['summary']?.toString() ?? '';
    final hasAiError = (_insights?['aiError']?.toString() ?? '').isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoRow('Detected Formation', formation),
        const SizedBox(height: 8),
        _buildInfoRow('Playing Style', style),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _ratingChip('ATTACK', attack, KineticNoirColors.primaryContainer)),
            const SizedBox(width: 10),
            Expanded(child: _ratingChip('POSSESSION', possession, KineticNoirColors.secondaryContainer)),
            const SizedBox(width: 10),
            Expanded(child: _ratingChip('PRESSING', pressing, KineticNoirColors.errorContainer)),
          ],
        ),
        if (hasAiError) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: KineticNoirColors.primaryContainer.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: KineticNoirColors.primaryContainer.withValues(alpha: 0.25)),
            ),
            child: const Text(
              'AI recommendations are using fallback data based on match statistics.',
              style: TextStyle(fontSize: 12, color: KineticNoirColors.onSurfaceVariant, height: 1.4),
            ),
          ),
        ],
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            summary,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: KineticNoirColors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  int _asInt(dynamic v) => v is num ? v.round() : 0;

  Widget _ratingChip(String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: KineticNoirColors.onSurface,
                  ),
                ),
                const Text(
                  ' / 100',
                  style: TextStyle(fontSize: 10, color: KineticNoirColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: KineticNoirColors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: KineticNoirColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTacticsBoard() {
    final myFormation = _formationDefaultPositions.containsKey(_detectedFormation ?? _savedTacticsFormation)
        ? (_detectedFormation ?? _savedTacticsFormation ?? '4-3-3')
        : '4-3-3';
    final enemyFormationRaw = _enemyFormation ?? '4-3-3';
    final enemyFormation = _formationDefaultPositions.containsKey(enemyFormationRaw) ? enemyFormationRaw : '4-3-3';
    final myRoleSlots = _formationRoleSlots[myFormation] ?? _formationRoleSlots['4-3-3']!;
    final enemyRoleSlots = _formationRoleSlots[enemyFormation] ?? _formationRoleSlots['4-3-3']!;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sports_soccer, color: KineticNoirColors.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'TACTICS BOARD',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: KineticNoirColors.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_isTacticsBoardLoaded)
                IconButton(
                  icon: const Icon(Icons.refresh, color: KineticNoirColors.onSurfaceVariant),
                  tooltip: 'Reset my team to default',
                  onPressed: () => _resetTacticsBoard(team: 1),
                ),
              if (_isEnemyTacticsBoardLoaded)
                IconButton(
                  icon: const Icon(Icons.refresh, color: KineticNoirColors.onSurfaceVariant),
                  tooltip: 'Reset opponent to default',
                  onPressed: () => _resetTacticsBoard(team: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildFormationDropdown(
                  label: 'My Team',
                  formation: myFormation,
                  onChanged: (value) {
                    if (value == null || value == myFormation) return;
                    final defaults = _formationDefaultPositions[value] ?? _formationDefaultPositions['4-3-3']!;
                    setState(() {
                      _detectedFormation = value;
                      _tacticsPositions = defaults.map((p) => Map<String, dynamic>.from(p)).toList();
                    });
                    _debouncedSaveTacticsBoard(value, team: 1);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFormationDropdown(
                  label: 'Opponent',
                  formation: enemyFormation,
                  onChanged: (value) {
                    if (value == null || value == enemyFormation) return;
                    final defaults = _mirrorPositions(_formationDefaultPositions[value] ?? _formationDefaultPositions['4-3-3']!);
                    setState(() {
                      _enemyFormation = value;
                      _enemyTacticsPositions = defaults;
                    });
                    _debouncedSaveTacticsBoard(value, team: 2);
                  },
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: [
                _TacticsLegendDot(color: Colors.red.shade400),
                const SizedBox(width: 6),
                const Text('My Team', style: TextStyle(fontSize: 12, color: KineticNoirColors.onSurfaceVariant)),
                const SizedBox(width: 16),
                _TacticsLegendDot(color: Colors.black, border: Colors.white),
                const SizedBox(width: 6),
                const Text('Opponent', style: TextStyle(fontSize: 12, color: KineticNoirColors.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (!_isTacticsBoardLoaded || !_isEnemyTacticsBoardLoaded)
            const Center(child: CircularProgressIndicator())
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final boardW = constraints.maxWidth;
                final boardH = (boardW * 105 / 68).clamp(300.0, 700.0);
                return SizedBox(
                  width: boardW,
                  height: boardH,
                  child: _DraggableTacticsBoard(
                    myPositions: _tacticsPositions,
                    enemyPositions: _enemyTacticsPositions,
                    myRoleSlots: myRoleSlots,
                    enemyRoleSlots: enemyRoleSlots,
                    onMyPositionChanged: (newPositions) {
                      setState(() => _tacticsPositions = newPositions);
                      _debouncedSaveTacticsBoard(myFormation, team: 1);
                    },
                    onEnemyPositionChanged: (newPositions) {
                      setState(() => _enemyTacticsPositions = newPositions);
                      _debouncedSaveTacticsBoard(enemyFormation, team: 2);
                    },
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFormationDropdown({
    required String label,
    required String formation,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KineticNoirColors.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: DropdownButtonHideUnderline(
            child: InputDecorator(
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              child: DropdownButton<String>(
                value: formation,
                isDense: true,
                isExpanded: true,
                items: _formationDefaultPositions.keys.map((f) {
                  return DropdownMenuItem(value: f, child: Text(f));
                }).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _TacticsLegendDot({required Color color, Color? border}) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: border != null ? Border.all(color: border, width: 1.5) : null,
      ),
    );
  }

  Widget _buildAIDrillRecommendations() {
    final drills = _insights?['drillRecommendations'] as List<dynamic>? ?? [];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.lightbulb, color: KineticNoirColors.primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'AI DRILL RECOMMENDATIONS',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: KineticNoirColors.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (drills.isNotEmpty)
            Column(
              children: drills
                  .map((d) => _buildDrillCard(d as Map<String, dynamic>))
                  .toList(),
            )
          else
            _emptyInsightNote(
              _insights?['hasData'] == true
                  ? 'No drill recommendations were generated for this match.'
                  : 'Upload and analyze a match video to unlock AI drill recommendations.',
            ),
        ],
      ),
    );
  }

  Widget _buildDrillCard(Map<String, dynamic> drill) {
    final title = drill['title']?.toString() ?? 'Drill';
    final description = drill['description']?.toString() ?? '';
    final difficulty = drill['difficulty']?.toString() ?? 'medium';
    final iconName = drill['icon']?.toString() ?? 'fitness_center';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KineticNoirColors.surfaceContainer,
        border: Border.all(color: KineticNoirColors.glassBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: KineticNoirColors.primaryContainer.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _resolveIcon(iconName),
              color: KineticNoirColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: KineticNoirColors.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _difficultyColor(difficulty).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        difficulty.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _difficultyColor(difficulty),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _resolveIcon(String name) {
    switch (name) {
      case 'directions_run':
        return Icons.directions_run;
      case 'sports_soccer':
        return Icons.sports_soccer;
      case 'flag':
        return Icons.flag;
      case 'timer':
        return Icons.timer;
      case 'groups':
        return Icons.groups;
      case 'fitness_center':
        return Icons.fitness_center;
      case 'speed':
        return Icons.speed;
      case 'crop_free':
        return Icons.crop_free;
      case 'shield':
        return Icons.shield;
      case 'emoji_events':
        return Icons.emoji_events;
      default:
        return Icons.fitness_center;
    }
  }

  Color _difficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return KineticNoirColors.secondaryContainer;
      case 'hard':
        return KineticNoirColors.errorContainer;
      case 'medium':
      default:
        return KineticNoirColors.primaryContainer;
    }
  }

  Widget _buildTrainingSchedule() {
    final scheduleSource = _savedSchedule.isNotEmpty
        ? _savedSchedule
        : (_insights?['trainingSchedule'] as List<dynamic>? ?? []);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today, color: KineticNoirColors.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'TRAINING SCHEDULE',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: KineticNoirColors.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_isEditingSchedule)
                IconButton(
                  icon: const Icon(Icons.close, color: KineticNoirColors.errorContainer),
                  tooltip: 'Cancel',
                  onPressed: _cancelEditSchedule,
                )
              else
                IconButton(
                  icon: const Icon(Icons.edit, color: KineticNoirColors.onSurfaceVariant),
                  tooltip: 'Edit',
                  onPressed: () {
                    setState(() => _isEditingSchedule = true);
                  },
                ),
              if (_isEditingSchedule)
                IconButton(
                  icon: _isSavingSchedule
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save, color: KineticNoirColors.primary),
                  tooltip: 'Save',
                  onPressed: _isSavingSchedule ? null : _saveSchedule,
                ),
              IconButton(
                icon: const Icon(Icons.add, color: KineticNoirColors.onSurfaceVariant),
                tooltip: 'Add Day',
                onPressed: _isAddingSchedule ? null : _showAddScheduleDialog,
              ),
              IconButton(
                icon: const Icon(Icons.autorenew, color: KineticNoirColors.onSurfaceVariant),
                tooltip: 'Regenerate',
                onPressed: _regenerateSchedule,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (scheduleSource.isEmpty)
            Column(
              children: [
                const Center(
                  child: Text(
                    'No training schedule set.',
                    style: TextStyle(color: KineticNoirColors.onSurfaceVariant),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: ElevatedButton.icon(
                    onPressed: _regenerateSchedule,
                    icon: const Icon(Icons.autorenew, size: 18),
                    label: const Text('Generate Schedule'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: KineticNoirColors.primaryContainer,
                      foregroundColor: KineticNoirColors.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            )
          else
            Column(
              children: scheduleSource.map((entry) {
                final item = entry as Map<String, dynamic>;
                final isToday = _isToday(item['day']?.toString() ?? '');
                return _isEditingSchedule
                    ? _buildEditableScheduleItem(item)
                    : _buildScheduleItem(item, isToday);
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildScheduleItem(Map<String, dynamic> item, bool isToday) {
    final day = item['day']?.toString() ?? '';
    final session = item['session']?.toString() ?? '';
    final time = item['time']?.toString() ?? '';
    final id = item['id']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isToday ? KineticNoirColors.primaryContainer.withOpacity(0.12) : KineticNoirColors.surfaceContainer,
        border: Border.all(
          color: isToday ? KineticNoirColors.primaryContainer : KineticNoirColors.glassBorder,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              day,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isToday ? KineticNoirColors.primary : KineticNoirColors.onSurface,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: KineticNoirColors.onSurface,
                  ),
                ),
                if (time.isNotEmpty)
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 12,
                      color: KineticNoirColors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (isToday)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: KineticNoirColors.primaryContainer,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'TODAY',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: KineticNoirColors.onPrimaryContainer,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: KineticNoirColors.errorContainer, size: 18),
            tooltip: 'Delete',
            onPressed: () => _deleteScheduleSlot(id, day),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableScheduleItem(Map<String, dynamic> item) {
    final sessionController = TextEditingController(text: item['session']?.toString() ?? '');
    final timeController = TextEditingController(text: item['time']?.toString() ?? '');
    final id = item['id']?.toString() ?? '';
    final day = item['day']?.toString() ?? '';

    return StatefulBuilder(
      builder: (context, setInner) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: KineticNoirColors.surfaceContainer,
            border: Border.all(color: KineticNoirColors.glassBorder),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 90,
                child: Text(
                  day,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: KineticNoirColors.onSurface,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    TextField(
                      controller: sessionController,
                      decoration: const InputDecoration(
                        hintText: 'Session (e.g. Passing Drills)',
                        isDense: true,
                        hintStyle: TextStyle(fontSize: 12),
                      ),
                      style: const TextStyle(fontSize: 14, color: KineticNoirColors.onSurface),
                      onChanged: (v) => _updateScheduleSlot(day, 'session', v),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: timeController,
                      decoration: const InputDecoration(
                        hintText: 'Time (e.g. 09:00 AM)',
                        isDense: true,
                        hintStyle: TextStyle(fontSize: 12),
                      ),
                      style: const TextStyle(fontSize: 12, color: KineticNoirColors.onSurfaceVariant),
                      onChanged: (v) => _updateScheduleSlot(day, 'time', v),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: KineticNoirColors.errorContainer, size: 18),
                onPressed: () => _deleteScheduleSlot(id, day),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveSchedule() async {
    setState(() => _isSavingSchedule = true);
    try {
      await _apiService.saveTrainingSchedule(_savedSchedule);
      setState(() => _isEditingSchedule = false);
    } catch (e) {
      print('Error saving schedule: $e');
    } finally {
      if (mounted) setState(() => _isSavingSchedule = false);
    }
  }

  void _cancelEditSchedule() {
    setState(() {
      _isEditingSchedule = false;
    });
    _loadSavedSchedule();
  }

  Future<void> _regenerateSchedule() async {
    try {
      final source = _savedSchedule.isNotEmpty
          ? _savedSchedule
          : (_insights?['trainingSchedule'] as List<dynamic>? ?? []);
      if (source.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No training schedule data available to regenerate.')),
        );
        return;
      }
      final schedule = await _apiService.regenerateTrainingSchedule(source);
      if (mounted && schedule != null) {
        setState(() {
          _savedSchedule = schedule;
        });
      }
    } catch (e) {
      print('Error regenerating schedule: $e');
    }
  }

  String _getTodayDayName() {
    final now = DateTime.now();
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[now.weekday - 1];
  }

  bool _isToday(String day) {
    if (day.isEmpty) return false;
    return day.toLowerCase() == _getTodayDayName().toLowerCase();
  }

  void _updateScheduleSlot(String day, String field, String value) {
    setState(() {
      for (final entry in _savedSchedule) {
        final item = entry as Map<String, dynamic>;
        if ((item['day']?.toString() ?? '').toLowerCase() == day.toLowerCase()) {
          item[field] = value;
        }
      }
    });
  }

  Future<void> _showAddScheduleDialog() async {
    setState(() => _isAddingSchedule = true);
    final dayController = TextEditingController(text: _getTodayDayName());
    final sessionController = TextEditingController();
    final timeController = TextEditingController();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) {
          return AlertDialog(
            backgroundColor: KineticNoirColors.surfaceContainer,
            title: const Text('Add Training Day', style: TextStyle(color: KineticNoirColors.onSurface)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: dayController,
                    decoration: const InputDecoration(
                      labelText: 'Day',
                      hintText: 'e.g. Monday',
                      labelStyle: TextStyle(color: KineticNoirColors.onSurfaceVariant),
                    ),
                    style: const TextStyle(color: KineticNoirColors.onSurface),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: sessionController,
                    decoration: const InputDecoration(
                      labelText: 'Session',
                      hintText: 'e.g. Passing Drills',
                      labelStyle: TextStyle(color: KineticNoirColors.onSurfaceVariant),
                    ),
                    style: const TextStyle(color: KineticNoirColors.onSurface),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: timeController,
                    decoration: const InputDecoration(
                      labelText: 'Time',
                      hintText: 'e.g. 09:00 AM',
                      labelStyle: TextStyle(color: KineticNoirColors.onSurfaceVariant),
                    ),
                    style: const TextStyle(color: KineticNoirColors.onSurface),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final day = dayController.text.trim();
                  final session = sessionController.text.trim();
                  final time = timeController.text.trim();
                  if (day.isEmpty || session.isEmpty || time.isEmpty) return;
                  Navigator.pop(context, {
                    'day': day,
                    'session': session,
                    'time': time,
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: KineticNoirColors.primaryContainer,
                  foregroundColor: KineticNoirColors.onPrimaryContainer,
                ),
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );

    setState(() => _isAddingSchedule = false);

    if (result == null) return;

    try {
      final created = await _apiService.addScheduleSlot(result);
      if (mounted && created != null) {
        setState(() {
          _savedSchedule.add(created as Map<String, dynamic>);
        });
      }
    } catch (e) {
      print('Error adding schedule slot: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to add schedule slot')),
        );
      }
    }
  }

  Future<void> _deleteScheduleSlot(String id, String day) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: KineticNoirColors.surfaceContainer,
        title: const Text('Delete Day', style: TextStyle(color: KineticNoirColors.onSurface)),
        content: Text('Remove $day from your training schedule?', style: const TextStyle(color: KineticNoirColors.onSurfaceVariant)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: KineticNoirColors.errorContainer),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (id.isEmpty) {
      setState(() {
        _savedSchedule.removeWhere(
          (e) => (e['day']?.toString() ?? '').toLowerCase() == day.toLowerCase(),
        );
      });
      return;
    }

    try {
      final ok = await _apiService.deleteScheduleSlot(id);
      if (mounted && ok) {
        setState(() {
          _savedSchedule.removeWhere(
            (e) => (e['id']?.toString() ?? '') == id,
          );
        });
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete schedule slot')),
        );
      }
    } catch (e) {
      print('Error deleting schedule slot: $e');
    }
  }

  Widget _buildRoleSlotExercises() {
    final roleExercises = _insights?['roleExercises'] as List<dynamic>? ?? [];

    final roleSlots = _formationRoleSlots[_detectedFormation ?? '4-3-3'] ??
        _formationRoleSlots['4-3-3']!;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.groups, color: KineticNoirColors.primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'ROLE-SPECIFIC EXERCISES',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: KineticNoirColors.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (roleExercises.isNotEmpty)
            Column(
              children: roleSlots.map((role) {
                final exercises = roleExercises
                    .where((e) => (e as Map<String, dynamic>)['role'] == role)
                    .map((e) => (e as Map<String, dynamic>)['exercise'])
                    .toList();
                return _buildRoleExerciseCard(role, exercises);
              }).toList(),
            )
          else
            _emptyInsightNote(
              _insights?['hasData'] == true
                  ? 'No role-specific exercises were generated for this match.'
                  : 'Upload and analyze a match video to unlock role-specific exercises.',
            ),
        ],
      ),
    );
  }

  Widget _buildRoleExerciseCard(String role, List<dynamic> exercises) {
    return _RoleExerciseCard(
      role: role,
      exercises: exercises,
    );
  }

}

class _RoleExerciseCard extends StatefulWidget {
  final String role;
  final List<dynamic> exercises;

  const _RoleExerciseCard({required this.role, required this.exercises});

  @override
  State<_RoleExerciseCard> createState() => _RoleExerciseCardState();
}

class _RoleExerciseCardState extends State<_RoleExerciseCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: KineticNoirColors.surfaceContainer,
        border: Border.all(color: KineticNoirColors.glassBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: KineticNoirColors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        widget.role,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: KineticNoirColors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.role,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: KineticNoirColors.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: widget.exercises.isEmpty
                  ? const Text(
                      'No exercises for this role.',
                      style: TextStyle(
                        fontSize: 13,
                        color: KineticNoirColors.onSurfaceVariant,
                      ),
                    )
                  : Column(
                      children: widget.exercises.map((e) {
                        final ex = e as Map<String, dynamic>;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                size: 16,
                                color: KineticNoirColors.primaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ex['title']?.toString() ?? ex.toString(),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: KineticNoirColors.onSurface,
                                      ),
                                    ),
                                    if (ex['focus'] != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(
                                          ex['focus'].toString(),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontStyle: FontStyle.italic,
                                            color: KineticNoirColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    if (ex['description'] != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          ex['description'].toString(),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: KineticNoirColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
        ],
      ),
    );
  }
}

class _DraggableTacticsBoard extends StatefulWidget {
  final List<Map<String, dynamic>> myPositions;
  final List<Map<String, dynamic>> enemyPositions;
  final List<String> myRoleSlots;
  final List<String> enemyRoleSlots;
  final void Function(List<Map<String, dynamic>>) onMyPositionChanged;
  final void Function(List<Map<String, dynamic>>) onEnemyPositionChanged;

  const _DraggableTacticsBoard({
    required this.myPositions,
    required this.enemyPositions,
    required this.myRoleSlots,
    required this.enemyRoleSlots,
    required this.onMyPositionChanged,
    required this.onEnemyPositionChanged,
  });

  @override
  State<_DraggableTacticsBoard> createState() => _DraggableTacticsBoardState();
}

class _DraggableTacticsBoardState extends State<_DraggableTacticsBoard> {
  late List<Map<String, dynamic>> _myPositions;
  late List<Map<String, dynamic>> _enemyPositions;
  String? _selectedKey;

  @override
  void initState() {
    super.initState();
    _myPositions = widget.myPositions.map((p) => Map<String, dynamic>.from(p)).toList();
    _enemyPositions = widget.enemyPositions.map((p) => Map<String, dynamic>.from(p)).toList();
  }

  @override
  void didUpdateWidget(covariant _DraggableTacticsBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.myPositions != widget.myPositions) {
      _myPositions = widget.myPositions.map((p) => Map<String, dynamic>.from(p)).toList();
    }
    if (oldWidget.enemyPositions != widget.enemyPositions) {
      _enemyPositions = widget.enemyPositions.map((p) => Map<String, dynamic>.from(p)).toList();
    }
  }

  void _updateMyPosition(int index, Offset ratio) {
    final dx = ratio.dx.clamp(0.0, 1.0);
    final dy = ratio.dy.clamp(0.0, 1.0);
    setState(() {
      _myPositions[index] = {
        'role': _myPositions[index]['role'],
        'x': dx,
        'y': dy,
      };
    });
    widget.onMyPositionChanged(_myPositions.map((p) => Map<String, dynamic>.from(p)).toList());
  }

  void _updateEnemyPosition(int index, Offset ratio) {
    final dx = ratio.dx.clamp(0.0, 1.0);
    final dy = ratio.dy.clamp(0.0, 1.0);
    setState(() {
      _enemyPositions[index] = {
        'role': _enemyPositions[index]['role'],
        'x': dx,
        'y': dy,
      };
    });
    widget.onEnemyPositionChanged(_enemyPositions.map((p) => Map<String, dynamic>.from(p)).toList());
  }

  void _select(String key) {
    setState(() => _selectedKey = key);
  }

  void _moveSelected(Offset ratio) {
    if (_selectedKey == null) return;
    final parts = _selectedKey!.split(':');
    final team = parts[0];
    final index = int.parse(parts[1]);
    if (team == 'my') {
      _updateMyPosition(index, ratio);
    } else {
      _updateEnemyPosition(index, ratio);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return Stack(
          children: [
            CustomPaint(
              size: Size(width, height),
              painter: _TacticsBoardPainter(),
            ),
            // Tap/drag anywhere on the pitch moves the selected player —
            // far easier than grabbing the small marker directly.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanUpdate: (details) {
                  final box = context.findRenderObject() as RenderBox;
                  final local = box.globalToLocal(details.globalPosition);
                  _moveSelected(Offset(local.dx / width, local.dy / height));
                },
                child: const SizedBox.expand(),
              ),
            ),
            ..._myPositions.asMap().entries.map((entry) {
              final index = entry.key;
              final pos = entry.value;
              final role = pos['role']?.toString() ?? '';
              final x = (pos['x'] as num?)?.toDouble() ?? 0.5;
              final y = (pos['y'] as num?)?.toDouble() ?? 0.5;
              final selected = _selectedKey == 'my:$index';
              return Positioned(
                left: x * width - 24,
                top: y * height - 24,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _select('my:$index');
                  },
                  onPanUpdate: (details) {
                    final box = context.findRenderObject() as RenderBox;
                    final local = box.globalToLocal(details.globalPosition);
                    _updateMyPosition(index, Offset(local.dx / width, local.dy / height));
                  },
                  child: _DraggableMarker(role: role, isEnemy: false, selected: selected),
                ),
              );
            }).toList(),
            ..._enemyPositions.asMap().entries.map((entry) {
              final index = entry.key;
              final pos = entry.value;
              final role = pos['role']?.toString() ?? '';
              final x = (pos['x'] as num?)?.toDouble() ?? 0.5;
              final y = (pos['y'] as num?)?.toDouble() ?? 0.5;
              final selected = _selectedKey == 'enemy:$index';
              return Positioned(
                left: x * width - 24,
                top: y * height - 24,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _select('enemy:$index'),
                  onPanUpdate: (details) {
                    final box = context.findRenderObject() as RenderBox;
                    final local = box.globalToLocal(details.globalPosition);
                    _updateEnemyPosition(index, Offset(local.dx / width, local.dy / height));
                  },
                  child: _DraggableMarker(role: role, isEnemy: true, selected: selected),
                ),
              );
            }).toList(),
            if (_selectedKey != null)
              const Positioned(
                left: 8,
                bottom: 8,
                child: _TacticsDragHint(),
              ),
          ],
        );
      },
    );
  }
}

class _TacticsDragHint extends StatelessWidget {
  const _TacticsDragHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'Selected - drag anywhere on the pitch to move',
        style: TextStyle(fontSize: 11, color: Colors.white),
      ),
    );
  }
}

class _DraggableMarker extends StatelessWidget {
  final String role;
  final bool isEnemy;
  final bool selected;

  const _DraggableMarker({required this.role, required this.isEnemy, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final Color fill;
    final Color textColor;
    if (isEnemy) {
      fill = Colors.black;
      textColor = Colors.white;
    } else {
      fill = Colors.red.shade400;
      textColor = Colors.white;
    }
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? KineticNoirColors.primary : Colors.white,
          width: selected ? 3 : 1.5,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: KineticNoirColors.primary.withValues(alpha: 0.9),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Text(
          role,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }
}

class _TacticsBoardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final pitchFill = Paint()..color = const Color(0xFF1B5E20);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), pitchFill);

    final stripeW = w / 12;
    final stripePaint = Paint()
      ..color = const Color(0x14FFFFFF)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 12; i += 2) {
      canvas.drawRect(Rect.fromLTWH(i * stripeW, 0, stripeW, h), stripePaint);
    }

    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), line);
    canvas.drawLine(Offset(0, h / 2), Offset(w, h / 2), line);
    final centerR = h * 0.12;
    canvas.drawCircle(Offset(w / 2, h / 2), centerR, line);
    canvas.drawCircle(Offset(w / 2, h / 2), 2.5, line..style = PaintingStyle.fill);
    line.style = PaintingStyle.stroke;

    final boxDepth = h * 0.14;
    final boxHalf = w * 0.30;
    final goalDepth = h * 0.05;
    final goalHalf = w * 0.11;
    for (final side in [0.0, h]) {
      final y0 = side == 0.0 ? 0.0 : h - boxDepth;
      final gy0 = side == 0.0 ? 0.0 : h - goalDepth;
      canvas.drawRect(Rect.fromLTRB(w / 2 - boxHalf, y0, w / 2 + boxHalf, side == 0.0 ? boxDepth : h), line);
      canvas.drawRect(Rect.fromLTRB(w / 2 - goalHalf, gy0, w / 2 + goalHalf, side == 0.0 ? goalDepth : h), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AnalysisResultsDialog extends StatefulWidget {
  final Map<String, dynamic> video;
  final Map<String, dynamic> analysis;
  final ApiService apiService;
  final VoidCallback? onReanalyze;

  const AnalysisResultsDialog({
    super.key,
    required this.video,
    required this.analysis,
    required this.apiService,
    this.onReanalyze,
  });

  @override
  State<AnalysisResultsDialog> createState() => _AnalysisResultsDialogState();
}

class _AnalysisResultsDialogState extends State<AnalysisResultsDialog> {
  int _tab = 0;
  int _narrowTeam = 1;

  Color _teamColor(String key) {
    final tc = widget.analysis['teamColors'] as Map<String, dynamic>?;
    final hex = tc?[key]?.toString();
    if (hex != null && hex.startsWith('#') && hex.length == 7) {
      return Color(int.parse('0xFF${hex.substring(1)}'));
    }
    return key == 'team1' ? Colors.red : Colors.blue;
  }

  Map<String, dynamic>? _teamStats(String key) {
    final ts = widget.analysis['teamStats'] as Map<String, dynamic>?;
    return ts?[key] as Map<String, dynamic>?;
  }

  List<dynamic> _teamHeatmap(String key) {
    final hm = key == 'team1' ? widget.analysis['heatmapTeam1'] : widget.analysis['heatmapTeam2'];
    if (hm is List) return hm;
    return const [];
  }

  // Approximate number of movement samples behind a team's heatmap: the count
  // of non-zero density cells. Used to flag low-sample heatmaps as
  // "insufficient data" rather than presenting a near-empty grid as confident.
  int _heatmapSampleCount(List<dynamic> grid) {
    var count = 0;
    for (final row in grid) {
      if (row is! List) continue;
      for (final v in row) {
        if (v is num && v > 0) count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.video['title']?.toString() ?? 'Analysis';
    final summary = widget.analysis['summary'] as Map<String, dynamic>? ?? widget.analysis;
    final team1Stats = _teamStats('team1');
    final team2Stats = _teamStats('team2');
    final team1Color = _teamColor('team1');
    final team2Color = _teamColor('team2');

    return Dialog(
      backgroundColor: KineticNoirColors.surfaceContainer,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960, maxHeight: 850),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(title),
            _buildTabBar(context),
            Expanded(child: _buildTabContent(context, summary, team1Stats, team2Stats, team1Color, team2Color)),
            if (widget.onReanalyze != null) _buildActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: KineticNoirColors.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.onReanalyze != null)
            IconButton(
              icon: const Icon(Icons.refresh, color: KineticNoirColors.onSurfaceVariant),
              tooltip: 'Re-analyze',
              onPressed: widget.onReanalyze,
            ),
        ],
      ),
    );
  }

  Widget _buildTabBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _buildTab(context, 0, 'SUMMARY'),
          _buildTab(context, 1, 'TEAM STATS'),
          _buildTab(context, 2, 'HEATMAPS'),
          _buildTab(context, 3, 'PLAYERS'),
        ],
      ),
    );
  }

  Widget _buildTab(BuildContext context, int index, String label) {
    final isSelected = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? KineticNoirColors.primaryContainer : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: 0.8,
              color: isSelected ? Colors.white : Colors.white60,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(BuildContext context, Map<String, dynamic> summary, Map<String, dynamic>? team1, Map<String, dynamic>? team2, Color t1c, Color t2c) {
    switch (_tab) {
      case 1:
        return _buildTeamStatsTab(context, team1, team2, t1c, t2c);
      case 2:
        return _buildHeatmapsTab(context, team1, team2, t1c, t2c);
      case 3:
        return _buildPlayersTab(context);
      default:
        return _buildSummaryTab(context, summary, team1, team2, t1c, t2c);
    }
  }

  Widget _buildSummaryTab(BuildContext context, Map<String, dynamic> summary, Map<String, dynamic>? team1, Map<String, dynamic>? team2, Color t1c, Color t2c) {
    final scalarEntries = summary.entries
        .where((e) => e.value is num || e.value is String)
        .where((e) => e.key != 'teamStats' && e.key != 'players' && e.key != 'heatmap' && e.key != 'formations' && e.key != 'playerStats')
        .toList();

    final possession = team1?['possessionPct'] ?? 0.0;
    final possession2 = team2?['possessionPct'] ?? 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      children: [
        ...scalarEntries.map((e) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                e.key,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
              Text(
                e.value.toString(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ],
          ),
        )),
        const SizedBox(height: 20),
        const Text(
          'BALL POSSESSION',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Colors.white54),
        ),
        const SizedBox(height: 8),
        PossessionBar(team1Pct: possession, team2Pct: possession2, team1Color: t1c, team2Color: t2c),
      ],
    );
  }

  Widget _buildTeamStatsTab(BuildContext context, Map<String, dynamic>? team1, Map<String, dynamic>? team2, Color t1c, Color t2c) {
    final width = MediaQuery.of(context).size.width;
    final narrow = width < 700;

    if (narrow) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                _segmentedButton(context, 1, 'Team 1', t1c),
                const SizedBox(width: 8),
                _segmentedButton(context, 2, 'Team 2', t2c),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: _buildSingleTeamCard(
                context,
                _narrowTeam == 1 ? team1 : team2,
                _narrowTeam == 1 ? t1c : t2c,
                _narrowTeam,
              ),
            ),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _buildSingleTeamCard(context, team1, t1c, 1)),
          const SizedBox(width: 16),
          Expanded(child: _buildSingleTeamCard(context, team2, t2c, 2)),
        ],
      ),
    );
  }

  Widget _segmentedButton(BuildContext context, int team, String label, Color color) {
    final isSelected = _narrowTeam == team;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _narrowTeam = team),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.2) : Colors.white10,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isSelected ? color : Colors.white24),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.white60,
            ),
          ),
        ),
      ),
    );
  }

  // Compact, single-team stat row: sport icon + label on the left, big
  // team-coloured value on the right, with a thin team-coloured meter. This
  // packs a full match-stats panel into a dense, coach-readable layout.
  Widget _statRow({
    required IconData icon,
    required String label,
    required double value,
    required String unit,
    required Color color,
    double max = 1,
  }) {
    final frac = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: Colors.white70,
                  ),
                ),
              ),
              Text(
                '${value.toStringAsFixed(1)}${unit.isNotEmpty ? ' $unit' : ''}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Container(
            height: 3,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: frac,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // A pressing metric is "insufficient" when the pipeline found zero
  // pressable frames for the team (no clearly-possessing opponent frames on
  // the clip). The proxy then returns 0.0 for every field — which must not be
  // shown as a confident computed value. This exact all-zero signature is what
  // compute_pressing_proxy emits for an empty sample, so it is a safe
  // "no data" detector without touching the pipeline output shape.
  bool _isPressingInsufficient(Map<String, dynamic>? pressing) {
    if (pressing == null) return true;
    final ppda = (pressing['ppdaProxy'] ?? 0).toDouble();
    final dbd = (pressing['avgDefenderBallDistM'] ?? 0).toDouble();
    final hp = (pressing['highPressPct'] ?? 0).toDouble();
    return ppda == 0 && dbd == 0 && hp == 0;
  }

  Widget _insufficientStatNote(String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(top: 2, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 13, color: Colors.white54),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 11, color: Colors.white54, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleTeamCard(BuildContext context, Map<String, dynamic>? stats, Color color, int teamNumber) {
    if (stats == null) {
      return const Center(child: Text('No data', style: TextStyle(color: Colors.white38)));
    }

    final avgSpeed = (stats['avgSpeedKmh'] ?? 0.0).toDouble();
    final totalDist = (stats['totalDistanceM'] ?? 0.0).toDouble();
    final highInt = (stats['highIntensityPct'] ?? 0.0).toDouble();
    final compact = (stats['compactnessM'] ?? 0.0).toDouble();
    final width = (stats['widthM'] ?? 0.0).toDouble();
    final depth = (stats['depthM'] ?? 0.0).toDouble();
    final pressing = stats['pressing'] as Map<String, dynamic>? ?? {};
    final zones = stats['zones'] as Map<String, dynamic>? ?? {};
    final def = (zones['defensive'] ?? 0).toDouble();
    final mid = (zones['middle'] ?? 0).toDouble();
    final att = (zones['attacking'] ?? 0).toDouble();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KineticNoirColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(
                teamNumber == 1 ? 'TEAM 1' : 'TEAM 2',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.8),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${(stats['possessionPct'] ?? 0).toStringAsFixed(1)}% POS',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // PHYSICAL
          _sectionLabel('PHYSICAL', color),
          _statRow(icon: Icons.speed, label: 'Speed', value: avgSpeed, unit: 'km/h', color: color, max: 12),
          _statRow(icon: Icons.directions_run, label: 'Distance', value: totalDist, unit: 'm', color: color, max: 400),
          _statRow(icon: Icons.flash_on, label: 'High Intensity', value: highInt, unit: '%', color: color, max: 100),
          const SizedBox(height: 12),

          // SHAPE — spatial stats shown against a mini pitch outline
          _sectionLabel('SHAPE', color),
          Row(
            children: [
              Expanded(
                child: MiniPitchShape(widthM: width, depthM: depth, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    _statRow(icon: Icons.crop_free, label: 'Compact', value: compact, unit: 'm', color: color, max: 60),
                    _statRow(icon: Icons.width_normal, label: 'Width', value: width, unit: 'm', color: color, max: 105),
                    _statRow(icon: Icons.height, label: 'Depth', value: depth, unit: 'm', color: color, max: 68),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // PRESSING
          _sectionLabel('PRESSING', color),
          if (_isPressingInsufficient(pressing))
            _insufficientStatNote(
              'Insufficient data — no possession events tracked for this team on this clip.',
              color,
            )
          else ...[
            _statRow(
              icon: Icons.shield,
              label: 'PPDA Proxy',
              value: (pressing['ppdaProxy'] ?? 0).toDouble(),
              unit: '',
              color: color,
              max: 20,
            ),
            _statRow(
              icon: Icons.circle,
              label: 'Def-Ball Dist',
              value: (pressing['avgDefenderBallDistM'] ?? 0).toDouble(),
              unit: 'm',
              color: color,
              max: 30,
            ),
            _statRow(
              icon: Icons.trending_up,
              label: 'High Press',
              value: (pressing['highPressPct'] ?? 0).toDouble(),
              unit: '%',
              color: color,
              max: 100,
            ),
          ],
          const SizedBox(height: 12),

          // ZONES — pitch-relative stacked bar with live split
          _sectionLabel('ZONES', color),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Column(
              children: [
                ZoneStackedBar(zones: zones, color: color),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _zoneChip('DEF', def, color),
                    _zoneChip('MID', mid, color),
                    _zoneChip('ATT', att, color),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(width: 3, height: 12, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _zoneChip(String label, double pct, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Colors.white54),
        ),
        const SizedBox(width: 4),
        Text(
          '${pct.toStringAsFixed(0)}%',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
        ),
      ],
    );
  }

  Widget _buildHeatmapsTab(BuildContext context, Map<String, dynamic>? team1, Map<String, dynamic>? team2, Color t1c, Color t2c) {
    final width = MediaQuery.of(context).size.width;
    final narrow = width < 700;

    if (narrow) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                _segmentedButton(context, 1, 'Team 1', t1c),
                const SizedBox(width: 8),
                _segmentedButton(context, 2, 'Team 2', t2c),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 380,
                child: HeatmapWidget(
                  data: _narrowTeam == 1 ? _teamHeatmap('team1') : _teamHeatmap('team2'),
                  rows: 120,
                  cols: 40,
                  label: _narrowTeam == 1 ? 'TEAM 1 MOVEMENT' : 'TEAM 2 MOVEMENT',
                  accent: _narrowTeam == 1 ? t1c : t2c,
                  samples: _heatmapSampleCount(_narrowTeam == 1 ? _teamHeatmap('team1') : _teamHeatmap('team2')),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SizedBox(
              height: 380,
              child: HeatmapWidget(
                data: _teamHeatmap('team1'),
                rows: 120,
                cols: 40,
                label: 'TEAM 1 MOVEMENT',
                accent: t1c,
                samples: _heatmapSampleCount(_teamHeatmap('team1')),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 380,
              child: HeatmapWidget(
                data: _teamHeatmap('team2'),
                rows: 120,
                cols: 40,
                label: 'TEAM 2 MOVEMENT',
                accent: t2c,
                samples: _heatmapSampleCount(_teamHeatmap('team2')),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayersTab(BuildContext context) {
    final players = widget.analysis['players'] as List<dynamic>? ?? [];
    if (players.isEmpty) {
      return const Center(child: Text('No player data available', style: TextStyle(color: Colors.white38)));
    }

    final team1Players = players.where((p) => (p as Map)['team'] == 1).toList();
    final team2Players = players.where((p) => (p as Map)['team'] == 2).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      children: [
        _buildPlayerTable(context, team1Players, 'TEAM 1 PLAYERS', _teamColor('team1')),
        const SizedBox(height: 16),
        _buildPlayerTable(context, team2Players, 'TEAM 2 PLAYERS', _teamColor('team2')),
      ],
    );
  }

  Widget _buildPlayerTable(BuildContext context, List<dynamic> players, String title, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(Colors.white10),
            columns: const [
              DataColumn(label: Text('ID', style: TextStyle(fontSize: 11, color: Colors.white70))),
              DataColumn(label: Text('Speed', style: TextStyle(fontSize: 11, color: Colors.white70))),
              DataColumn(label: Text('Dist', style: TextStyle(fontSize: 11, color: Colors.white70))),
              DataColumn(label: Text('Max Spd', style: TextStyle(fontSize: 11, color: Colors.white70))),
            ],
            rows: players.map((p) {
              final pm = p as Map<String, dynamic>;
              return DataRow(
                cells: [
                  DataCell(Text('${pm['id']}', style: const TextStyle(fontSize: 12, color: Colors.white))),
                  DataCell(Text('${(pm['speed_avg_kmh'] ?? 0).toStringAsFixed(1)}', style: const TextStyle(fontSize: 12, color: Colors.white))),
                  DataCell(Text('${(pm['distance_m'] ?? 0).toStringAsFixed(0)}m', style: const TextStyle(fontSize: 12, color: Colors.white))),
                  DataCell(Text('${(pm['speed_max_kmh'] ?? 0).toStringAsFixed(1)}', style: const TextStyle(fontSize: 12, color: Colors.white))),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (widget.onReanalyze != null)
            ElevatedButton.icon(
              onPressed: widget.onReanalyze,
              icon: const Icon(Icons.refresh),
              label: const Text('Re-analyze'),
              style: ElevatedButton.styleFrom(
                backgroundColor: KineticNoirColors.primaryContainer,
                foregroundColor: KineticNoirColors.onPrimaryContainer,
              ),
            ),
        ],
      ),
    );
  }
}


