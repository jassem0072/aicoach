import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import '../widgets/glass_card.dart';
import '../services/api_service.dart';
import 'match_detail_screen.dart';

class MatchCenterBody extends StatefulWidget {
  const MatchCenterBody({super.key});

  @override
  State<MatchCenterBody> createState() => _MatchCenterBodyState();
}

class _MatchCenterBodyState extends State<MatchCenterBody> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _liveMatch;
  List<dynamic> _lastMatches = [];
  Map<String, dynamic>? _nextFavoriteMatch;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _apiService.getLiveMatch(),
        _apiService.getLastFavoriteResults(),
        _apiService.getNextFavoriteMatch(),
      ]);
      setState(() {
        _liveMatch = results[0] as Map<String, dynamic>?;
        _lastMatches = results[1] as List<dynamic>;
        _nextFavoriteMatch = results[2] as Map<String, dynamic>?;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading matches: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: KineticNoirColors.primary),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            KineticNoirTheme.marginMobile,
            80,
            KineticNoirTheme.marginMobile,
            16,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildNextFavoriteMatch(),
              if (_liveMatch != null) ...[
                const SizedBox(height: KineticNoirTheme.stackLg),
                _buildLiveMatch(),
              ],
              const SizedBox(height: KineticNoirTheme.stackLg),
              _buildSectionTitle('LAST MATCHES'),
              const SizedBox(height: KineticNoirTheme.stackMd),
              _buildLastMatches(),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: KineticNoirColors.primary,
            letterSpacing: 1.2,
          ),
    );
  }

  Widget _buildNextFavoriteMatch() {
    if (_nextFavoriteMatch == null || (_nextFavoriteMatch!.isEmpty)) {
      return const SizedBox.shrink();
    }

    final match = _nextFavoriteMatch!;
    final homeTeam = match['homeTeam'] ?? 'HOME';
    final awayTeam = match['awayTeam'] ?? 'AWAY';
    final homeTeamFull = match['homeTeamFull'] ?? homeTeam;
    final awayTeamFull = match['awayTeamFull'] ?? awayTeam;
    final time = match['time'] ?? '';
    final league = match['league'] ?? 'LEAGUE';

    return GestureDetector(
      onTap: () {
        final matchId = match['id'];
        if (matchId != null) {
          final intMatchId = matchId is int ? matchId : int.tryParse(matchId.toString()) ?? 0;
          if (intMatchId > 0) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MatchDetailScreen(matchId: intMatchId),
              ),
            );
          }
        }
      },
      child: GlassCard(
        leftBorder: const BorderSide(
          color: KineticNoirColors.primaryContainer,
          width: 4,
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: KineticNoirColors.primaryContainer.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'NEXT MATCH',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: KineticNoirColors.primaryContainer,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                  ),
                ),
                Text(
                  league.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: KineticNoirColors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        homeTeamFull,
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        homeTeam,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: KineticNoirColors.primaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Text(
                      'VS',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 36,
                            color: KineticNoirColors.primaryContainer,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      time,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: KineticNoirColors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        awayTeamFull,
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        awayTeam,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: KineticNoirColors.primaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveMatch() {
    if (_liveMatch == null) {
      return GlassCard(
        child: Center(
          child: Text(
            'No live match',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: KineticNoirColors.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    final match = _liveMatch!;
    final homeTeam = match['homeTeam'] ?? 'HOME';
    final awayTeam = match['awayTeam'] ?? 'AWAY';
    final homeScore = match['homeScore'] ?? 0;
    final awayScore = match['awayScore'] ?? 0;
    final minute = match['minute'] ?? 0;
    final league = match['league'] ?? 'LEAGUE';

    return GestureDetector(
      onTap: () {
        final matchId = match['id'];
        if (matchId != null) {
          final intMatchId = matchId is int ? matchId : int.tryParse(matchId.toString()) ?? 0;
          if (intMatchId > 0) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MatchDetailScreen(matchId: intMatchId),
              ),
            );
          }
        }
      },
      child: GlassCard(
        leftBorder: const BorderSide(
          color: KineticNoirColors.primaryContainer,
          width: 4,
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: KineticNoirColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "LIVE • $minute'",
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: KineticNoirColors.primaryContainer,
                          ),
                    ),
                  ],
                ),
                Text(
                  league.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: KineticNoirColors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildTeamColumn(context, homeTeam),
                Column(
                  children: [
                    Text(
                      '$homeScore - $awayScore',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 48,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: KineticNoirColors.primaryContainer.withOpacity(0.1),
                        border: Border.all(
                          color: KineticNoirColors.primaryContainer.withOpacity(0.2),
                        ),
                      ),
                      child: Text(
                        'EST. xG ${match['xG']?['home'] ?? '0.0'} - ${match['xG']?['away'] ?? '0.0'}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: KineticNoirColors.primaryContainer,
                            ),
                      ),
                    ),
                  ],
                ),
                _buildTeamColumn(context, awayTeam),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamColumn(BuildContext context, String code) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: KineticNoirColors.surfaceContainer,
            border: Border.all(color: KineticNoirColors.glassBorder),
          ),
          child: Center(
            child: Icon(
              Icons.sports_soccer,
              size: 48,
              color: KineticNoirColors.onSurface.withOpacity(0.5),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          code,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ],
    );
  }

  Widget _buildLastMatches() {
    if (_lastMatches.isEmpty) {
      return GlassCard(
        child: Center(
          child: Text(
            'No recent matches',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: KineticNoirColors.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    return Column(
      children: _lastMatches.map((match) {
        final homeTeam = match['homeTeam'] ?? 'HOME';
        final awayTeam = match['awayTeam'] ?? 'AWAY';
        final homeScore = match['homeScore'] ?? 0;
        final awayScore = match['awayScore'] ?? 0;
        final result = match['result'] ?? '';
        final league = match['league'] ?? '';

        Color resultColor;
        String resultLabel;
        switch (result) {
          case 'W':
            resultColor = KineticNoirColors.primaryContainer;
            resultLabel = 'W';
            break;
          case 'L':
            resultColor = KineticNoirColors.error;
            resultLabel = 'L';
            break;
          default:
            resultColor = KineticNoirColors.onSurfaceVariant;
            resultLabel = 'D';
        }

        return GestureDetector(
          onTap: () {
            final matchId = match['id'];
            if (matchId != null) {
              final intMatchId = matchId is int ? matchId : int.tryParse(matchId.toString()) ?? 0;
              if (intMatchId > 0) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MatchDetailScreen(matchId: intMatchId),
                  ),
                );
              }
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(homeTeam, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: resultColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            resultLabel,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: resultColor,
                                  fontWeight: FontWeight.w700,
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$homeScore - $awayScore',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        if (league.isNotEmpty)
                          Text(
                            league.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: KineticNoirColors.onSurfaceVariant,
                                  fontSize: 9,
                                ),
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Text(awayTeam, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
