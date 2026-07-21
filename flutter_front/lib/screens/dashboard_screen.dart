import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/news_card.dart';
import '../services/api_service.dart';

class DashboardBody extends StatefulWidget {
  const DashboardBody({super.key});

  @override
  State<DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends State<DashboardBody> {
  final ApiService _apiService = ApiService();
  List<dynamic> _news = [];
  Map<String, dynamic>? _coachingTip;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      final results = await Future.wait([
        _apiService.getNews(),
        _apiService.getCoachingTip(),
      ]);
      
      setState(() {
        _news = results[0] as List<dynamic>;
        _coachingTip = results[1] as Map<String, dynamic>?;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading dashboard data: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: KineticNoirColors.primary,
        ),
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
              _buildAIInsightCard(context),
              const SizedBox(height: KineticNoirTheme.stackLg),
              _buildNewsFeed(context),
              const SizedBox(height: 16),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildAIInsightCard(BuildContext context) {
    final tip = _coachingTip?['tip'] as String?;
    final date = _coachingTip?['date'] as String?;

    return GlassCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.psychology_outlined,
                          color: KineticNoirColors.secondaryFixed,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'ADVICE OF THE DAY',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: KineticNoirColors.secondaryFixed,
                                  fontSize: 10,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (date != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        date,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: KineticNoirColors.onSurfaceVariant,
                              fontSize: 9,
                            ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      tip ?? 'Loading advice...',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            height: 1.4,
                          ),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 120),
                decoration: const BoxDecoration(
                  color: KineticNoirColors.surfaceContainerHigh,
                ),
                child: const Center(
                  child: Icon(
                    Icons.psychology,
                    size: 48,
                    color: KineticNoirColors.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsFeed(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'INTELLIGENCE FEED',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      letterSpacing: -0.5,
                    ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(
              Icons.trending_up,
              color: KineticNoirColors.primaryContainer,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 190,
          child: _news.isEmpty
              ? Center(
                  child: Text(
                    'No news available',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: KineticNoirColors.onSurfaceVariant,
                        ),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _news.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final article = _news[index];
                    final category = article['category']?.toString().toUpperCase() ?? 'NEWS';
                    
                    Color categoryColor;
                    switch (category) {
                      case 'TACTICAL':
                        categoryColor = KineticNoirColors.primaryContainer;
                        break;
                      case 'SCOUTING':
                        categoryColor = KineticNoirColors.secondaryFixed;
                        break;
                      case 'TRANSFER':
                        categoryColor = KineticNoirColors.tertiaryFixed;
                        break;
                      default:
                        categoryColor = KineticNoirColors.primary;
                    }
                    
                    return NewsCard(
                      imageUrl: article['imageUrl'] ?? '',
                      category: category,
                      title: article['title'] ?? 'No title',
                      categoryColor: categoryColor,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
