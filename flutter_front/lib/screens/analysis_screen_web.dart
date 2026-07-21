import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;
import 'package:flutter/material.dart';
import '../config/colors.dart';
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
    return _WebVideoPlayer(videoId: videoId, streamUrl: streamUrl);
  }
}

class _WebVideoPlayer extends StatefulWidget {
  final int? videoId;
  final String? streamUrl;

  const _WebVideoPlayer({this.videoId, this.streamUrl});

  @override
  State<_WebVideoPlayer> createState() => _WebVideoPlayerState();
}

class _WebVideoPlayerState extends State<_WebVideoPlayer> {
  String _viewId = '';
  web.HTMLVideoElement? _videoEl;
  bool _isVideoReady = false;

  @override
  void initState() {
    super.initState();
    _viewId = 'pitch-sense-video-${widget.videoId ?? DateTime.now().microsecondsSinceEpoch}';
    _initVideo();
  }

  @override
  void didUpdateWidget(covariant _WebVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoId != widget.videoId || oldWidget.streamUrl != widget.streamUrl) {
      _viewId = 'pitch-sense-video-${widget.videoId ?? DateTime.now().microsecondsSinceEpoch}';
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    if (widget.streamUrl == null) return;
    setState(() => _isVideoReady = false);
    _videoEl?.remove();
    _videoEl = null;
    final token = await ApiService().authServiceToken;
    final url = token != null ? '${widget.streamUrl}?token=$token' : widget.streamUrl!;
    final videoEl = web.HTMLVideoElement()
      ..src = url
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..controls = true
      ..loop = true;
    _videoEl = videoEl;
    ui_web.platformViewRegistry.registerViewFactory(_viewId, (int id) => videoEl);
    if (mounted) setState(() => _isVideoReady = true);
  }

  @override
  void dispose() {
    _videoEl?.pause();
    _videoEl?.remove();
    _videoEl = null;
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
            : _isVideoReady
                ? HtmlElementView(viewType: _viewId)
                : const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
