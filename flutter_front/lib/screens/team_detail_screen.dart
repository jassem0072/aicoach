import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import '../widgets/glass_card.dart';
import '../services/api_service.dart';
import 'match_detail_screen.dart';

class TeamDetailScreen extends StatefulWidget {
  final int teamId;
  final ApiService? apiService;

  const TeamDetailScreen({super.key, required this.teamId, this.apiService});

  @override
  State<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends State<TeamDetailScreen> {
  late final ApiService _apiService;
  Map<String, dynamic>? _team;
  List<dynamic> _squad = [];
  Map<String, dynamic>? _fixtures;
  bool _isLoading = true;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _apiService.getTeam(widget.teamId),
        _apiService.getTeamSquad(widget.teamId),
        _apiService.getTeamFixtures(widget.teamId),
        _apiService.getFavorites(),
      ]);

      setState(() {
        _team = results[0] as Map<String, dynamic>?;
        _squad = results[1] as List<dynamic>;
        _fixtures = results[2] as Map<String, dynamic>?;
        final favs = results[3] as List<dynamic>;
        _isFavorite = favs.any((f) => f['teamId'] == widget.teamId);
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading team detail: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite() async {
    if (_team == null) return;
    final teamName = _team!['name'] ?? 'Unknown';
    final crest = _team!['logo'] as String?;

    if (_isFavorite) {
      await _apiService.removeFavorite(widget.teamId);
      setState(() => _isFavorite = false);
    } else {
      await _apiService.addFavorite({
        'teamId': widget.teamId,
        'teamName': teamName,
        'teamCrest': crest,
      });
      setState(() => _isFavorite = true);
    }
  }

  Map<String, List<dynamic>> _groupSquadByPosition(List<dynamic> squad) {
    final groups = <String, List<dynamic>>{};
    for (final player in squad) {
      final pos = (player['position'] ?? 'Unknown').toString().toUpperCase();
      groups.putIfAbsent(pos, () => []).add(player);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KineticNoirColors.background,
      appBar: AppBar(
        backgroundColor: KineticNoirColors.surface.withOpacity(0.85),
        title: Text(
          _team?['name']?.toString().toUpperCase() ?? 'TEAM DETAIL',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 16,
                letterSpacing: 1.2,
              ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.star : Icons.star_border,
              color: _isFavorite ? KineticNoirColors.secondaryFixed : KineticNoirColors.onSurface,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: KineticNoirColors.primary))
          : _team == null
              ? Center(
                  child: Text(
                    'Team not found',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: KineticNoirColors.onSurfaceVariant,
                        ),
                  ),
                )
              : CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(KineticNoirTheme.marginMobile),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _buildTeamHeader(),
                          const SizedBox(height: KineticNoirTheme.stackLg),
                          _buildSectionTitle('SQUAD'),
                          const SizedBox(height: KineticNoirTheme.stackMd),
                          _buildSquad(),
                          const SizedBox(height: KineticNoirTheme.stackLg),
                          _buildSectionTitle('LAST MATCHES'),
                          const SizedBox(height: KineticNoirTheme.stackMd),
                          _buildLastMatches(),
                          const SizedBox(height: KineticNoirTheme.stackLg),
                          _buildSectionTitle('NEXT MATCH'),
                          const SizedBox(height: KineticNoirTheme.stackMd),
                          _buildNextMatch(),
                        ]),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildTeamHeader() {
    return GlassCard(
      child: Row(
        children: [
          if (_team!['logo'] != null && (_team!['logo'] as String).isNotEmpty)
            Image.network(
              _team!['logo'],
              width: 64,
              height: 64,
              errorBuilder: (_, __, ___) => Container(
                width: 64,
                height: 64,
                color: KineticNoirColors.surfaceContainer,
                child: Icon(Icons.sports_soccer, color: KineticNoirColors.onSurfaceVariant),
              ),
            )
          else
            Container(
              width: 64,
              height: 64,
              color: KineticNoirColors.surfaceContainer,
              child: Icon(Icons.sports_soccer, color: KineticNoirColors.onSurfaceVariant),
            ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _team!['name'] ?? 'Unknown',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (_team!['country'] != null)
                  Text(
                    _team!['country'],
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: KineticNoirColors.primary,
            letterSpacing: 1.2,
          ),
    );
  }

  Widget _buildSquad() {
    if (_squad.isEmpty) {
      return GlassCard(
        child: Text(
          'Squad data not available',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: KineticNoirColors.onSurfaceVariant,
              ),
        ),
      );
    }

    final grouped = _groupSquadByPosition(_squad);
    final positionOrder = ['GOALKEEPER', 'DEFENDER', 'MIDFIELDER', 'FORWARD'];
    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) {
        final aIndex = positionOrder.indexWhere((p) => a.key.startsWith(p));
        final bIndex = positionOrder.indexWhere((p) => b.key.startsWith(p));
        if (aIndex == -1 && bIndex == -1) return a.key.compareTo(b.key);
        if (aIndex == -1) return 1;
        if (bIndex == -1) return -1;
        return aIndex.compareTo(bIndex);
      });

    return Column(
      children: sortedEntries.map((entry) {
        final posName = entry.key;
        final players = entry.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              posName,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: KineticNoirColors.secondaryFixed,
                  ),
            ),
            const SizedBox(height: 8),
            ...players.map((player) => Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: KineticNoirColors.glassBackground,
                    border: Border(
                      left: BorderSide(color: KineticNoirColors.glassBorder),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (player['photo'] != null && (player['photo'] as String).isNotEmpty)
                        Image.network(
                          player['photo'],
                          width: 28,
                          height: 28,
                          errorBuilder: (_, __, ___) => Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: KineticNoirColors.surfaceContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.person, size: 16, color: KineticNoirColors.onSurfaceVariant),
                          ),
                        )
                      else
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: KineticNoirColors.surfaceContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.person, size: 16, color: KineticNoirColors.onSurfaceVariant),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          player['name'] ?? 'Unknown',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      if (player['number'] != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: KineticNoirColors.surfaceContainerHigh,
                            border: Border.all(color: KineticNoirColors.glassBorder),
                          ),
                          child: Text(
                            '#${player['number']}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                    ],
                  ),
                )),
            const SizedBox(height: 16),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildLastMatches() {
    final last = _fixtures?['last'] as List<dynamic>? ?? [];
    if (last.isEmpty) {
      return GlassCard(
        child: Text(
          'No recent matches',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: KineticNoirColors.onSurfaceVariant,
              ),
        ),
      );
    }

    return Column(
      children: last.map((match) {
        final fixture = match['fixture'];
        final teams = match['teams'];
        final goals = match['goals'];
        final league = match['league'];
        final date = DateTime.tryParse(fixture['date'] ?? '');
        final dateStr = date != null ? '${date.day}/${date.month}/${date.year}' : '';

        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MatchDetailScreen(matchId: fixture['id'] as int),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(teams['home']['name'] ?? 'HOME', style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: KineticNoirColors.surfaceContainerHigh,
                          border: Border.all(color: KineticNoirColors.glassBorder),
                        ),
                        child: Text(
                          '${goals['home'] ?? 0} - ${goals['away'] ?? 0}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      Expanded(child: Text(teams['away']['name'] ?? 'AWAY', style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(league?['name'] ?? '', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: KineticNoirColors.onSurfaceVariant), overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      Text(dateStr, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: KineticNoirColors.onSurfaceVariant)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNextMatch() {
    final next = _fixtures?['next'] as List<dynamic>? ?? [];
    if (next.isEmpty) {
      return GlassCard(
        child: Text(
          'No upcoming matches',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: KineticNoirColors.onSurfaceVariant,
              ),
        ),
      );
    }

    final match = next.first;
    final fixture = match['fixture'];
    final teams = match['teams'];
    final league = match['league'];
    final date = DateTime.tryParse(fixture['date'] ?? '');
    final dateStr = date != null ? '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}' : '';

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MatchDetailScreen(matchId: fixture['id'] as int),
          ),
        );
      },
      child: GlassCard(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(teams['home']['name'] ?? 'HOME', style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text(
                  'VS',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: KineticNoirColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Expanded(child: Text(teams['away']['name'] ?? 'AWAY', style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(league?['name'] ?? '', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: KineticNoirColors.onSurfaceVariant), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Text(dateStr, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: KineticNoirColors.onSurfaceVariant)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
