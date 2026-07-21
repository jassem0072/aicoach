import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import '../screens/analysis_content.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';

class AnalysisBody extends StatefulWidget {
  const AnalysisBody({super.key});

  @override
  State<AnalysisBody> createState() => _AnalysisBodyState();
}

class _AnalysisBodyState extends State<AnalysisBody> {
  @override
  Widget build(BuildContext context) {
    return AnalysisContent(
      videoPlayerBuilder: _buildVideoPlayer,
    );
  }

  Widget _buildVideoPlayer(
    BuildContext context,
    int? videoId,
    String? streamUrl,
    bool isAnalyzed,
  ) {
    return _MobileVideoPlayer(videoId: videoId, streamUrl: streamUrl);
  }
}

class _MobileVideoPlayer extends StatefulWidget {
  final int? videoId;
  final String? streamUrl;

  const _MobileVideoPlayer({this.videoId, this.streamUrl});

  @override
  State<_MobileVideoPlayer> createState() => _MobileVideoPlayerState();
}

class _MobileVideoPlayerState extends State<_MobileVideoPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant _MobileVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoId != widget.videoId || oldWidget.streamUrl != widget.streamUrl) {
      _disposeController();
      _init();
    }
  }

  Future<void> _init() async {
    if (widget.streamUrl == null) {
      setState(() => _error = true);
      return;
    }
    try {
      final headers = ApiService().authHeaders;
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.streamUrl!),
        httpHeaders: headers,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await controller.initialize();
      if (mounted) {
        setState(() {
          _controller = controller;
          _isInitialized = true;
        });
        controller.play();
        controller.setLooping(true);
      } else {
        controller.dispose();
      }
    } catch (e) {
      if (mounted) setState(() => _error = true);
    }
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
    _isInitialized = false;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: widget.videoId == null
            ? const Center(
                child: Text('No video selected.',
                    style: TextStyle(color: KineticNoirColors.onSurfaceVariant)),
              )
            : (_isInitialized && _controller != null)
                ? AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio,
                    child: VideoPlayer(_controller!),
                  )
                : _error
                    ? const Center(
                        child: Text('Unable to load video preview.',
                            style: TextStyle(color: KineticNoirColors.onSurfaceVariant)),
                      )
                    : const Center(
                        child: CircularProgressIndicator(),
                      ),
      ),
    );
  }
}
