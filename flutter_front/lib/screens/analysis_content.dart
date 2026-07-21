import 'dart:async';
import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import '../screens/upload_video_dialog.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/heatmap_widget.dart';

typedef VideoPlayerBuilder = Widget Function(
  BuildContext context,
  int? videoId,
  String? streamUrl,
  bool isAnalyzed,
);

class AnalysisContent extends StatefulWidget {
  final VideoPlayerBuilder videoPlayerBuilder;
  final ApiService? apiService;

  const AnalysisContent({super.key, required this.videoPlayerBuilder, this.apiService});

  @override
  State<AnalysisContent> createState() => _AnalysisContentState();
}

class _AnalysisContentState extends State<AnalysisContent> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  List<dynamic> _videos = [];
  bool _isLoadingVideos = false;
  int? _selectedVideoId;
  Map<String, dynamic>? _analysis;
  String _analysisStatus = 'none';
  bool _isAnalyzing = false;
  double _analysisProgress = 0;
  String? _analysisMessage;
  String? _error;
  Timer? _pollTimer;
  bool _isSelecting = false;

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadVideos() async {
    setState(() => _isLoadingVideos = true);
    try {
      final videos = await _apiService.getMyVideos();
      if (mounted) {
        setState(() {
          _videos = videos;
          _isLoadingVideos = false;
          if (_selectedVideoId == null && videos.isNotEmpty) {
            final analyzed = videos.where((v) =>
              (v['analysisStatus']?.toString() ?? 'none') == 'completed'
            ).toList();
            final target = analyzed.isNotEmpty ? analyzed.last : videos.first;
            _selectedVideoId = target['id'] as int?;
            _loadAnalysisForSelected();
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingVideos = false);
    }
  }

  Future<void> _loadAnalysisForSelected() async {
    if (_selectedVideoId == null) return;
    _pollTimer?.cancel();
    try {
      final result = await _apiService.getVideoAnalysis(_selectedVideoId!);
      final status = await _apiService.getAnalysisStatus(_selectedVideoId!);
      if (!mounted) return;
      final analysisData = result ?? status?['result'];
      setState(() {
        _analysis = analysisData;
        _analysisStatus = status?['status']?.toString() ?? 'none';
        _analysisProgress = (status?['progress'] as num? ?? 0).toDouble();
        _analysisMessage = status?['message']?.toString();
      });
      if (_analysisStatus == 'queued' || _analysisStatus == 'processing') {
        _startPolling();
      }
    } catch (e) {
      // ignore — selection just has no analysis yet
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (_selectedVideoId == null) return;
      try {
        final status = await _apiService.getAnalysisStatus(_selectedVideoId!);
        if (!mounted) return;
        final st = status?['status']?.toString() ?? 'none';
        final prog = (status?['progress'] as num? ?? 0).toDouble();
        final msg = status?['message']?.toString();
        final result = status?['result'];
        setState(() {
          _analysisStatus = st;
          _analysisProgress = prog;
          _analysisMessage = msg;
          if (st == 'completed' && result != null) _analysis = result;
        });
        if (st == 'completed' || st == 'failed') {
          _pollTimer?.cancel();
        }
      } catch (_) {
        _pollTimer?.cancel();
      }
    });
  }

  Future<void> _selectVideo(int id) async {
    if (_isSelecting) return;
    _isSelecting = true;
    _pollTimer?.cancel();
    setState(() {
      _selectedVideoId = id;
      _analysis = null;
      _analysisStatus = 'none';
      _error = null;
    });
    await _loadAnalysisForSelected();
    _isSelecting = false;
  }

  Future<void> _deleteVideo(int id, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: KineticNoirColors.surface,
        title: const Text('Delete Video', style: TextStyle(color: KineticNoirColors.onSurface)),
        content: Text('Delete "$title" and all its data? This cannot be undone.', style: const TextStyle(color: KineticNoirColors.onSurfaceVariant)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('DELETE', style: TextStyle(color: KineticNoirColors.error))),
        ],
      ),
    );
    if (confirm != true) return;

    final success = await _apiService.deleteVideo(id);
    if (!mounted) return;

    if (success) {
      setState(() {
        _videos = _videos.where((v) => v['id'] != id).toList();
        if (_selectedVideoId == id) {
          _selectedVideoId = _videos.isNotEmpty ? (_videos.first['id'] as int?) : null;
          _analysis = null;
          _analysisStatus = 'none';
          _error = null;
          if (_selectedVideoId != null) _loadAnalysisForSelected();
        }
      });
    } else {
      setState(() => _error = 'Failed to delete video.');
    }
  }

  Future<void> _onUploadPressed() async {
    final uploaded = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) => const UploadVideoDialog(),
    );
    if (uploaded != null && uploaded['video'] != null) {
      await _loadVideos();
      final newId = uploaded['video']['id'] as int?;
      if (newId != null) {
        await _selectVideo(newId);
      }
    }
  }

  Future<void> _runAnalysis() async {
    if (_selectedVideoId == null) return;
    setState(() {
      _isAnalyzing = true;
      _analysisStatus = 'queued';
      _analysisProgress = 0;
      _error = null;
    });
    try {
      final res = await _apiService.triggerAnalysis(_selectedVideoId!);
      if (res == null) {
        setState(() {
          _isAnalyzing = false;
          _error = 'Failed to start analysis.';
        });
        return;
      }
      _startPolling();
    } catch (e) {
      setState(() {
        _isAnalyzing = false;
        _error = 'Failed to start analysis: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasAnalysis = _analysis != null && _analysisStatus == 'completed';
    final isBusy = _analysisStatus == 'queued' || _analysisStatus == 'processing';
    final streamUrl = _selectedVideoId != null
        ? _apiService.rawVideoStreamUrl(_selectedVideoId!)
        : null;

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
              _buildUploadSection(context),
              const SizedBox(height: KineticNoirTheme.stackLg),
              _buildVideoList(),
              const SizedBox(height: KineticNoirTheme.stackLg),
              widget.videoPlayerBuilder(
                context,
                _selectedVideoId,
                streamUrl,
                false,
              ),
              const SizedBox(height: 12),
              _buildAnalyzeButton(isBusy),
              if (isBusy) _buildProgress(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!,
                      style: const TextStyle(
                          color: KineticNoirColors.errorContainer, fontSize: 12)),
                ),
              const SizedBox(height: KineticNoirTheme.stackLg),
              if (hasAnalysis) ...[
                _buildPerformanceMetrics(),
                const SizedBox(height: KineticNoirTheme.stackLg),
                _buildHeatmapAndAISummary(context),
                const SizedBox(height: KineticNoirTheme.stackLg),
                _buildPerformanceTrend(context),
              ] else
                _buildEmptyAnalysis(),
              const SizedBox(height: 16),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadSection(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          const Icon(Icons.cloud_upload, color: KineticNoirColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'MATCH FOOTAGE',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: KineticNoirColors.onSurface,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Upload a match video to generate AI analysis.',
                  style: TextStyle(
                    fontSize: 11,
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: _onUploadPressed,
            icon: const Icon(Icons.upload),
            label: const Text('UPLOAD'),
            style: ElevatedButton.styleFrom(
              backgroundColor: KineticNoirColors.primaryContainer,
              foregroundColor: KineticNoirColors.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoList() {
    final selectedVideo = _videos.firstWhere(
      (v) => v['id'] == _selectedVideoId,
      orElse: () => {},
    );
    final selectedTitle = selectedVideo['title']?.toString() ?? 'Select a video';

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.video_library, color: KineticNoirColors.primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'SELECT VIDEO',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: KineticNoirColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoadingVideos)
            const Center(child: CircularProgressIndicator())
          else if (_videos.isEmpty)
            const Text('No videos yet. Upload a match video above.',
                style: TextStyle(color: KineticNoirColors.onSurfaceVariant))
          else
            InkWell(
              onTap: () => _showVideoPicker(),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  color: KineticNoirColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: KineticNoirColors.primary.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.playlist_play, color: KineticNoirColors.primary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        selectedTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: KineticNoirColors.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.arrow_drop_down, color: KineticNoirColors.onSurfaceVariant),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showVideoPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => GestureDetector(
        onTap: () {},
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          decoration: const BoxDecoration(
            color: KineticNoirColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: KineticNoirColors.onSurfaceVariant.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.video_library, color: KineticNoirColors.primary),
                    SizedBox(width: 12),
                    Text(
                      'SELECT VIDEO TO ANALYZE',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: KineticNoirColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _videos.length,
                  itemBuilder: (context, index) {
                    final v = _videos[index] as Map<String, dynamic>;
                    final id = v['id'] as int?;
                    final status = (v['analysisStatus']?.toString() ?? 'none');
                    final selected = id == _selectedVideoId;
                    final thumb = v['thumbnailUrl']?.toString();
                    final title = v['title']?.toString() ?? 'Video $id';

                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        _selectVideo(id!);
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? KineticNoirColors.primaryContainer.withOpacity(0.15)
                              : Colors.transparent,
                          border: Border(
                            bottom: BorderSide(
                              color: KineticNoirColors.onSurfaceVariant.withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: SizedBox(
                                width: 64,
                                height: 42,
                                child: thumb != null && thumb.isNotEmpty
                                    ? Image.network(
                                        thumb,
                                        fit: BoxFit.cover,
                                        width: 64,
                                        height: 42,
                                        loadingBuilder: (context, child, progress) {
                                          if (progress == null) return child;
                                          return const SizedBox(
                                            width: 64,
                                            height: 42,
                                            child: Center(
                                              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                            ),
                                          );
                                        },
                                        errorBuilder: (_, __, ___) =>
                                            _videoThumbPlaceholder(small: true),
                                      )
                                    : _videoThumbPlaceholder(small: true),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                      color: selected ? KineticNoirColors.primary : KineticNoirColors.onSurface,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    status == 'completed' ? 'Analyzed' : status,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: KineticNoirColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: KineticNoirColors.error, size: 20),
                              onPressed: () {
                                Navigator.pop(context);
                                _deleteVideo(id!, title);
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            const SizedBox(width: 8),
                            if (selected)
                              Icon(Icons.check_circle, color: KineticNoirColors.primary, size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoThumbPlaceholder({bool small = false}) {
    return Container(
      width: small ? 64 : 72,
      height: small ? 42 : 48,
      color: const Color(0xFF10331C),
      child: Center(
        child: Icon(
          Icons.play_arrow,
          size: small ? 16 : 20,
          color: Colors.white54,
        ),
      ),
    );
  }

  Widget _buildAnalyzeButton(bool isBusy) {
    final canAnalyze = _selectedVideoId != null && !isBusy && !_isAnalyzing;
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: canAnalyze ? _runAnalysis : null,
            icon: _isAnalyzing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.analytics),
            label: Text(_isAnalyzing ? 'Analyzing...' : 'ANALYZE'),
            style: ElevatedButton.styleFrom(
              backgroundColor: KineticNoirColors.primaryContainer,
              foregroundColor: KineticNoirColors.onPrimaryContainer,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgress() {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(value: _analysisProgress / 100),
          const SizedBox(height: 6),
          Text(
            _analysisMessage ?? 'Analyzing...',
            style: const TextStyle(
              fontSize: 11,
              color: KineticNoirColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAnalysis() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI ANALYSIS',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: KineticNoirColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _selectedVideoId == null
                ? 'Select a video above to view its analysis.'
                : 'No analysis yet. Press ANALYZE to generate AI insights '
                    'from this match video.',
            style: const TextStyle(color: KineticNoirColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Dynamic sections driven by the real analysis result.
  // -------------------------------------------------------------------------

  Widget _buildPerformanceMetrics() {
    final team1 = (_analysis?['teamStats']?['team1'] as Map<String, dynamic>?) ?? {};
    final ball = (_analysis?['ballControl'] as Map<String, dynamic>?) ?? {};
    final possession = (ball['team1'] as num? ?? 0).toDouble();
    final topSpeed = _topSpeed();
    final avgSpeed = (team1['avgSpeedKmh'] as num? ?? 0).toDouble();
    final distance = (team1['totalDistanceM'] as num? ?? 0).toDouble();

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        _buildMetricCard(
          icon: Icons.speed,
          label: 'Top Speed',
          value: topSpeed.toStringAsFixed(1),
          unit: 'km/h',
          iconColor: KineticNoirColors.primary,
        ),
        _buildMetricCard(
          icon: Icons.bolt,
          label: 'Avg Speed',
          value: avgSpeed.toStringAsFixed(1),
          unit: 'km/h',
          iconColor: KineticNoirColors.secondaryFixedDim,
        ),
        _buildMetricCard(
          icon: Icons.straighten,
          label: 'Distance',
          value: distance >= 1000
              ? (distance / 1000).toStringAsFixed(1)
              : distance.toStringAsFixed(0),
          unit: distance >= 1000 ? 'km' : 'm',
          iconColor: KineticNoirColors.onSurfaceVariant,
        ),
        _buildMetricCard(
          icon: Icons.sports_soccer,
          label: 'Possession',
          value: possession.toStringAsFixed(0),
          unit: '%',
          iconColor: KineticNoirColors.tertiaryFixed,
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String label,
    required String value,
    String? unit,
    required Color iconColor,
  }) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(height: 6),
          Flexible(
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: KineticNoirColors.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: KineticNoirColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (unit != null) ...[
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      unit,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: KineticNoirColors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeatmapAndAISummary(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSpeedHeatmap(context),
              const SizedBox(height: 16),
              _buildAISummary(context),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: constraints.maxWidth * 0.35,
              child: _buildSpeedHeatmap(context),
            ),
            const SizedBox(width: 16),
            Expanded(child: _buildAISummary(context)),
          ],
        );
      },
    );
  }

  /// Team heatmaps rendered from backend density grids with fire colors.
  Widget _buildSpeedHeatmap(BuildContext context) {
    final team1Heatmap = (_analysis?['teamStats']?['team1']?['heatmap'] as List<dynamic>?) ?? const [];
    final team2Heatmap = (_analysis?['teamStats']?['team2']?['heatmap'] as List<dynamic>?) ?? const [];
    final teamColors = (_analysis?['teamColors'] as Map<String, dynamic>?) ?? {};
    final color1 = _hexToColor(teamColors['team1']?.toString()) ?? Colors.red;
    final color2 = _hexToColor(teamColors['team2']?.toString()) ?? Colors.blue;

    final hasHeatmap1 = team1Heatmap.isNotEmpty && team1Heatmap.first is List;
    final hasHeatmap2 = team2Heatmap.isNotEmpty && team2Heatmap.first is List;

    if (!hasHeatmap1 && !hasHeatmap2) {
      return GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'SPEED HEATMAP (MAX SPEED)',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: KineticNoirColors.onSurfaceVariant,
                          fontSize: 11,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.map, size: 18, color: KineticNoirColors.primary),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'No heatmap data.',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: KineticNoirColors.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'SPEED HEATMAP (MAX SPEED)',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: KineticNoirColors.onSurfaceVariant,
                        fontSize: 11,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.map, size: 18, color: KineticNoirColors.primary),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 400) {
                return Column(
                  children: [
                    _buildTeamHeatmapPanel(context, 'TEAM 1', color1, team1Heatmap),
                    const SizedBox(height: 12),
                    _buildTeamHeatmapPanel(context, 'TEAM 2', color2, team2Heatmap),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: _buildTeamHeatmapPanel(context, 'TEAM 1', color1, team1Heatmap)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildTeamHeatmapPanel(context, 'TEAM 2', color2, team2Heatmap)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTeamHeatmapPanel(BuildContext context, String label, Color teamColor, List<dynamic> rawHeatmap) {
    final hasData = rawHeatmap.isNotEmpty && rawHeatmap.first is List;
    final heatmap = hasData
        ? rawHeatmap.map((row) => (row as List).map((v) => (v as num).toDouble()).toList()).toList()
        : <List<double>>[];
    final rows = heatmap.length;
    final cols = rows > 0 ? heatmap[0].length : 0;

    int sampleCount = 0;
    for (final row in heatmap) {
      for (final v in row) {
        if (v > 0) sampleCount++;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: teamColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: KineticNoirColors.onSurfaceVariant,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 260,
          child: hasData && heatmap.isNotEmpty
              ? HeatmapWidget(
                  data: heatmap,
                  rows: rows,
                  cols: cols,
                  label: '',
                  accent: teamColor,
                  samples: sampleCount,
                )
              : Center(
                  child: Text(
                    'No data',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: KineticNoirColors.onSurfaceVariant,
                        ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildAISummary(BuildContext context) {
    final ball = (_analysis?['ballControl'] as Map<String, dynamic>?) ?? {};
    final possession = (ball['team1'] as num? ?? 0).toDouble();
    final topSpeed = _topSpeed();
    final team1 = (_analysis?['teamStats']?['team1'] as Map<String, dynamic>?) ?? {};
    final distance = (team1['totalDistanceM'] as num? ?? 0).toDouble();

    final summary = 'Top player speed reached ${topSpeed.toStringAsFixed(1)} km/h with '
        '${possession.toStringAsFixed(0)}% possession and '
        '${distance >= 1000 ? (distance / 1000).toStringAsFixed(1) + ' km' : distance.toStringAsFixed(0) + ' m'} '
        'of distance covered by your team.';
    final quote = 'Push high-intensity sprint intervals to raise the team top speed '
        'and protect possession in the final third.';

    return GlassCard(
      leftBorder: const BorderSide(
        color: KineticNoirColors.primaryContainer,
        width: 4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: KineticNoirColors.primaryContainer.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.smart_toy, size: 18, color: KineticNoirColors.primary),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  "Coach's AI Recommendation",
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 18),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            summary,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: KineticNoirColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KineticNoirColors.glassBackground,
              border: const Border(left: BorderSide(color: KineticNoirColors.glassBorder)),
            ),
            child: Text(
              '"$quote"',
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                fontStyle: FontStyle.italic,
                color: KineticNoirColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Trend built from each player's MAX speed (real data), same bar design.
  Widget _buildPerformanceTrend(BuildContext context) {
    final players = (_analysis?['players'] as List<dynamic>?) ?? [];
    final speeds = players
        .map((p) => (p['speed_max_kmh'] as num? ?? 0).toDouble())
        .toList();
    final maxSpeed = speeds.fold<double>(0, (a, b) => b > a ? b : a);
    final minSpeed =
        speeds.fold<double>(double.infinity, (a, b) => b < a ? b : a);

    if (players.isEmpty || maxSpeed == 0) {
      return GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PLAYER TOP SPEEDS (km/h)',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'No speed data.',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: KineticNoirColors.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    final norm = speeds.map((s) => s / maxSpeed).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PLAYER TOP SPEEDS (km/h)',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: KineticNoirColors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 128,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(norm.length, (index) {
                  final isPeak = speeds[index] == maxSpeed && maxSpeed > 0;
                  return Container(
                    width: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    child: FractionallySizedBox(
                      heightFactor: norm[index].clamp(0.05, 1.0),
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isPeak
                              ? KineticNoirColors.primary
                              : KineticNoirColors.surfaceContainerHighest,
                          boxShadow: isPeak
                              ? [
                                  BoxShadow(
                                    color: KineticNoirColors.primary.withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, -4),
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${speeds.length} PLAYERS',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: KineticNoirColors.onSurfaceVariant,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                child: Text(
                  'MIN ${minSpeed.toStringAsFixed(1)} km/h',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: KineticNoirColors.primary,
                      ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
              Expanded(
                child: Text(
                  'PEAK ${maxSpeed.toStringAsFixed(1)} km/h',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: KineticNoirColors.primary,
                      ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _topSpeed() {
    final players = (_analysis?['players'] as List<dynamic>?) ?? [];
    double max = 0;
    for (final p in players) {
      final s = (p['speed_max_kmh'] as num? ?? 0).toDouble();
      if (s > max) max = s;
    }
    return max;
  }

  Color? _hexToColor(String? hex) {
    if (hex == null || !hex.startsWith('#') || hex.length != 7) return null;
    return Color(int.parse('0xFF${hex.substring(1)}'));
  }
}

