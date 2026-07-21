import 'package:flutter/material.dart';
import 'dart:async';
import '../config/colors.dart';
import '../config/theme.dart';
import '../widgets/glass_card.dart';
import '../services/api_service.dart';
import 'team_detail_screen.dart';

class TeamSearchScreen extends StatefulWidget {
  const TeamSearchScreen({super.key, this.apiService});

  final ApiService? apiService;

  @override
  State<TeamSearchScreen> createState() => _TeamSearchScreenState();
}

class _TeamSearchScreenState extends State<TeamSearchScreen> {
  late final ApiService _apiService;
  final TextEditingController _controller = TextEditingController();
  List<dynamic> _results = [];
  bool _isLoading = false;
  Set<int> _favoriteIds = {};
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favs = await _apiService.getFavorites();
    setState(() {
      _favoriteIds = favs.map((f) => f['teamId'] as int).toSet();
    });
  }

  Future<void> _search(String query) async {
    if (query.trim().length < 2) {
      setState(() => _results = []);
      return;
    }

    setState(() => _isLoading = true);
    final teams = await _apiService.searchTeams(query);
    setState(() {
      _results = teams;
      _isLoading = false;
    });
  }

  Future<void> _toggleFavorite(Map<String, dynamic> team) async {
    final teamId = team['id'] as int;
    final teamName = team['name'] as String;
    final crest = team['logo'] as String?;

    if (_favoriteIds.contains(teamId)) {
      await _apiService.removeFavorite(teamId);
      setState(() => _favoriteIds.remove(teamId));
    } else {
      await _apiService.addFavorite({
        'teamId': teamId,
        'teamName': teamName,
        'teamCrest': crest,
      });
      setState(() => _favoriteIds.add(teamId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KineticNoirColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: KineticNoirColors.surface.withOpacity(0.85),
            title: Text(
              'SEARCH TEAMS',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 16,
                    letterSpacing: 1.2,
                  ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  style: Theme.of(context).textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: 'Search by team name...',
                    hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: KineticNoirColors.onSurfaceVariant,
                        ),
                    prefixIcon: const Icon(Icons.search, color: KineticNoirColors.onSurfaceVariant),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: KineticNoirColors.onSurfaceVariant),
                            onPressed: () {
                              _controller.clear();
                              _search('');
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    if (_debounce?.isActive ?? false) _debounce!.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), () {
                      _search(value);
                    });
                  },
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(KineticNoirTheme.marginMobile),
            sliver: _buildResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_isLoading) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: CircularProgressIndicator(color: KineticNoirColors.primary),
          ),
        ),
      );
    }

    if (_controller.text.trim().isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'Type a team name to search',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
            ),
          ),
        ),
      );
    }

    if (_results.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No teams found',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final team = _results[index];
          final teamId = team['id'] as int;
          final isFav = _favoriteIds.contains(teamId);

          return GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TeamDetailScreen(teamId: teamId),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: GlassCard(
                child: Row(
                  children: [
                    if (team['logo'] != null && (team['logo'] as String).isNotEmpty)
                      Image.network(
                        team['logo'],
                        width: 48,
                        height: 48,
                        errorBuilder: (_, __, ___) => Container(
                          width: 48,
                          height: 48,
                          color: KineticNoirColors.surfaceContainer,
                          child: Icon(Icons.sports_soccer, color: KineticNoirColors.onSurfaceVariant),
                        ),
                      )
                    else
                      Container(
                        width: 48,
                        height: 48,
                        color: KineticNoirColors.surfaceContainer,
                        child: Icon(Icons.sports_soccer, color: KineticNoirColors.onSurfaceVariant),
                      ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            team['name'] ?? 'Unknown',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            team['country'] ?? '',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: KineticNoirColors.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        isFav ? Icons.star : Icons.star_border,
                        color: isFav ? KineticNoirColors.secondaryFixed : KineticNoirColors.onSurfaceVariant,
                      ),
                      onPressed: () => _toggleFavorite(team),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        childCount: _results.length,
      ),
    );
  }
}
