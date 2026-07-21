import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import '../widgets/glass_card.dart';
import '../services/api_service.dart';

class MatchDetailScreen extends StatefulWidget {
  final int matchId;
  final ApiService? apiService;

  const MatchDetailScreen({super.key, required this.matchId, this.apiService});

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late final ApiService _apiService;
  Map<String, dynamic>? _matchData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    _loadMatch();
  }

  Future<void> _loadMatch() async {
    setState(() => _isLoading = true);
    final data = await _apiService.getMatchDetail(widget.matchId);
    setState(() {
      _matchData = data;
      _isLoading = false;
    });
  }

  bool get _isPastMatch {
    if (_matchData == null) return false;
    final fixture = _matchData!['fixture'];
    final status = fixture['status']['short'] ?? 'NS';
    return status == 'FT' || status == 'AET' || status == 'PEN';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KineticNoirColors.background,
      appBar: AppBar(
        backgroundColor: KineticNoirColors.surface.withOpacity(0.85),
        title: Text(
          _matchData != null
              ? '${_matchData!['teams']['home']['name']} vs ${_matchData!['teams']['away']['name']}'
              : 'MATCH DETAIL',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 16,
                letterSpacing: 1.2,
              ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: KineticNoirColors.primary))
          : _matchData == null
              ? Center(
                  child: Text(
                    'Match not found',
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
                          _buildHeader(),
                          const SizedBox(height: KineticNoirTheme.stackLg),
                          if (_isPastMatch) ...[
                            _buildSectionTitle('LINEUPS'),
                            const SizedBox(height: KineticNoirTheme.stackMd),
                            _buildLineups(),
                            const SizedBox(height: KineticNoirTheme.stackLg),
                            _buildSectionTitle('EVENTS'),
                            const SizedBox(height: KineticNoirTheme.stackMd),
                            _buildEvents(),
                            const SizedBox(height: KineticNoirTheme.stackLg),
                            _buildSectionTitle('STATISTICS'),
                            const SizedBox(height: KineticNoirTheme.stackMd),
                            _buildStats(),
                          ] else ...[
                            _buildSectionTitle('MATCH INFO'),
                            const SizedBox(height: KineticNoirTheme.stackMd),
                            _buildMatchInfo(),
                          ],
                        ]),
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

  Widget _buildHeader() {
    final fixture = _matchData!['fixture'];
    final teams = _matchData!['teams'];
    final goals = _matchData!['goals'];
    final league = _matchData!['league'];
    final date = DateTime.tryParse(fixture['date'] ?? '');
    final dateStr = date != null ? '${date.day}/${date.month}/${date.year}' : '';
    final timeStr = date != null ? '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}' : '';

    return GlassCard(
      child: Column(
        children: [
          if (league != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                league['name']?.toString().toUpperCase() ?? '',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: KineticNoirColors.onSurfaceVariant,
                    ),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: Column(
                  children: [
                    if (teams['home']['logo'] != null && (teams['home']['logo'] as String).isNotEmpty)
                      Image.network(teams['home']['logo'], width: 48, height: 48, errorBuilder: (_, __, ___) => _buildPlaceholderIcon())
                    else
                      _buildPlaceholderIcon(),
                    const SizedBox(height: 8),
                    Text(
                      teams['home']['name'] ?? 'HOME',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Text(
                    _isPastMatch ? '${goals['home'] ?? 0} - ${goals['away'] ?? 0}' : 'VS',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 36,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fixture['status']['long'] ?? 'Scheduled',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: KineticNoirColors.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
              Expanded(
                child: Column(
                  children: [
                    if (teams['away']['logo'] != null && (teams['away']['logo'] as String).isNotEmpty)
                      Image.network(teams['away']['logo'], width: 48, height: 48, errorBuilder: (_, __, ___) => _buildPlaceholderIcon())
                    else
                      _buildPlaceholderIcon(),
                    const SizedBox(height: 8),
                    Text(
                      teams['away']['name'] ?? 'AWAY',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$dateStr  $timeStr',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: KineticNoirColors.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          if (fixture['venue'] != null && fixture['venue']['name'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                fixture['venue']['name'],
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: KineticNoirColors.onSurfaceVariant,
                    ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderIcon() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: KineticNoirColors.surfaceContainer,
        border: Border.all(color: KineticNoirColors.glassBorder),
      ),
      child: Icon(Icons.sports_soccer, color: KineticNoirColors.onSurfaceVariant, size: 32),
    );
  }

  Widget _buildLineups() {
    final lineups = _matchData!['lineups'];
    if (lineups == null || lineups.isEmpty) {
      return GlassCard(
        child: Text(
          'Lineups not available',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: KineticNoirColors.onSurfaceVariant,
              ),
        ),
      );
    }

    final home = lineups[0];
    final away = lineups[1] ?? lineups[0];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildTeamLineup(context, home, false)),
        const SizedBox(width: 12),
        Expanded(child: _buildTeamLineup(context, away, true)),
      ],
    );
  }

  Widget _buildTeamLineup(BuildContext context, Map<String, dynamic> lineup, bool isSecondary) {
    final formation = lineup['formation'] ?? '?';
    final startXI = lineup['startXI'] as List<dynamic>? ?? [];
    final substitutes = lineup['substitutes'] as List<dynamic>? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: KineticNoirColors.glassBorder),
            ),
          ),
          child: Text(
            '${lineup['team']['name'] ?? 'TEAM'} ($formation)',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isSecondary ? KineticNoirColors.secondaryFixed : KineticNoirColors.primary,
                ),
          ),
        ),
        const SizedBox(height: 8),
        ...startXI.map((p) => _buildPlayerItem(p, isSecondary)).toList(),
        if (substitutes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'SUBS',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: KineticNoirColors.onSurfaceVariant,
                  fontSize: 10,
                ),
          ),
          const SizedBox(height: 4),
          ...substitutes.map((p) => _buildPlayerItem(p, isSecondary, isSub: true)).toList(),
        ],
      ],
    );
  }

  Widget _buildPlayerItem(Map<String, dynamic> player, bool isSecondary, {bool isSub = false}) {
    final playerData = player['player'] ?? {};
    return Container(
      margin: EdgeInsets.only(bottom: isSub ? 2 : 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isSub ? KineticNoirColors.surfaceContainerLow : KineticNoirColors.glassBackground,
        border: Border(
          left: BorderSide(
            color: isSub ? KineticNoirColors.glassBorder : (isSecondary ? KineticNoirColors.secondaryContainer : KineticNoirColors.primaryContainer),
            width: isSub ? 1 : 2,
          ),
        ),
      ),
      child: Row(
        children: [
          if (playerData['photo'] != null && (playerData['photo'] as String).isNotEmpty)
            Image.network(playerData['photo'], width: 20, height: 20, errorBuilder: (_, __, ___) => _buildMiniAvatar())
          else
            _buildMiniAvatar(),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              playerData['name'] ?? 'Unknown',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: isSub ? FontWeight.w400 : FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniAvatar() {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
        color: KineticNoirColors.surfaceContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.person, size: 12, color: KineticNoirColors.onSurfaceVariant),
    );
  }

  Widget _buildEvents() {
    final events = _matchData!['events'];
    if (events == null || events.isEmpty) {
      return GlassCard(
        child: Text(
          'Events not available',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: KineticNoirColors.onSurfaceVariant,
              ),
        ),
      );
    }

    final sorted = List<Map<String, dynamic>>.from(events);
    sorted.sort((a, b) => (a['time']['elapsed'] ?? 0).compareTo(b['time']['elapsed'] ?? 0));

    return Column(
      children: sorted.map((event) {
        final time = event['time']['elapsed'] ?? 0;
        final type = event['type']?.toString().toUpperCase() ?? 'EVENT';
        final player = event['player']?['name'] ?? '';
        final detail = event['detail']?.toString().toUpperCase() ?? '';
        final assist = event['assist']?['name'];

        IconData icon;
        Color color;
        bool isFilled = false;

        switch (type) {
          case 'GOAL':
            icon = Icons.sports_soccer;
            color = KineticNoirColors.primaryContainer;
            isFilled = true;
            break;
          case 'CARD':
            icon = detail.contains('RED') ? Icons.rectangle : Icons.rectangle;
            color = detail.contains('RED') ? KineticNoirColors.error : KineticNoirColors.secondaryFixed;
            isFilled = detail.contains('RED');
            break;
          case 'SUBSTITUTION':
            icon = Icons.sync;
            color = KineticNoirColors.secondaryFixed;
            isFilled = false;
            break;
          default:
            icon = Icons.circle;
            color = KineticNoirColors.onSurfaceVariant;
            isFilled = false;
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isFilled ? color : KineticNoirColors.surfaceContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isFilled ? KineticNoirColors.surfaceContainer : KineticNoirColors.glassBorder,
                  width: 1,
                ),
              ),
              child: Icon(icon, size: 14, color: isFilled ? KineticNoirColors.onPrimaryContainer : color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$time' • ${type}${detail.isNotEmpty ? ' ($detail)' : ''}",
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: color,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    player,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (assist != null)
                    Text(
                      'Assist: $assist',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: KineticNoirColors.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                    ),
                ],
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildStats() {
    final stats = _matchData!['statistics'];
    if (stats == null || stats.isEmpty) {
      return GlassCard(
        child: Text(
          'Statistics not available',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: KineticNoirColors.onSurfaceVariant,
              ),
        ),
      );
    }

    final widgets = <Widget>[];
    for (final stat in stats) {
      final type = stat['type']?.toString().toUpperCase() ?? '';
      final homeVal = stat['home']?.toString() ?? '0';
      final awayVal = stat['away']?.toString() ?? '0';

      double? homeNum;
      double? awayNum;
      try {
        homeNum = double.parse(homeVal);
        awayNum = double.parse(awayVal);
      } catch (_) {}

      if (homeNum != null && awayNum != null && (homeNum + awayNum) > 0) {
        final total = homeNum + awayNum;
        final homePct = homeNum / total;
        widgets.add(Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(homeVal, style: Theme.of(context).textTheme.labelSmall),
                Text(type, style: Theme.of(context).textTheme.labelSmall),
                Text(awayVal, style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              height: 6,
              decoration: const BoxDecoration(
                color: KineticNoirColors.surfaceContainerHighest,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: (homePct * 100).toInt(),
                    child: Container(color: KineticNoirColors.primaryContainer),
                  ),
                  Expanded(
                    flex: ((1 - homePct) * 100).toInt(),
                    child: Container(color: KineticNoirColors.secondaryContainer),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ));
      } else {
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(homeVal, style: Theme.of(context).textTheme.labelSmall),
              Text(type, style: Theme.of(context).textTheme.labelSmall),
              Text(awayVal, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ));
      }
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widgets,
      ),
    );
  }

  Widget _buildMatchInfo() {
    final fixture = _matchData!['fixture'];
    final league = _matchData!['league'];
    final date = DateTime.tryParse(fixture['date'] ?? '');
    final dateStr = date != null ? '${date.day}/${date.month}/${date.year}' : '';
    final timeStr = date != null ? '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}' : '';

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Competition', league?['name'] ?? 'Unknown'),
          _buildInfoRow('Date', dateStr),
          _buildInfoRow('Kickoff', timeStr),
          _buildInfoRow('Venue', fixture['venue']?['name'] ?? 'Unknown'),
          _buildInfoRow('Status', fixture['status']['long'] ?? 'Scheduled'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: KineticNoirColors.onSurfaceVariant,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
