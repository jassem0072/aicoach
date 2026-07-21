import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Mobile implementation of [VideoPlayerView].
///
/// Streams the source URL directly with the auth headers attached (ExoPlayer
/// honours request headers), so no blob/Base64 dance is needed.
class VideoPlayerView extends StatefulWidget {
  final String sourceUrl;
  final Map<String, String> headers;
  final bool autoplay;
  final bool muted;
  final bool showControls;

  const VideoPlayerView({
    super.key,
    required this.sourceUrl,
    required this.headers,
    this.autoplay = false,
    this.muted = false,
    this.showControls = true,
  });

  @override
  State<VideoPlayerView> createState() => _VideoPlayerViewState();
}

class _VideoPlayerViewState extends State<VideoPlayerView> {
  late VideoPlayerController _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.sourceUrl),
        httpHeaders: widget.headers,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await _controller.initialize();
      if (widget.muted) {
        await _controller.setVolume(0);
      }
      if (widget.autoplay) {
        await _controller.play();
      }
      if (mounted) {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Unable to load video';
        });
      }
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (!_loading && _error == null)
          Center(
            child: AspectRatio(
              aspectRatio: _controller.value.isInitialized
                  ? _controller.value.aspectRatio
                  : 16 / 9,
              child: VideoPlayer(_controller),
            ),
          ),
        if (_loading)
          const Center(child: CircularProgressIndicator()),
        if (_error != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('RETRY'),
                  ),
                ],
              ),
            ),
          ),
        if (!_loading && _error == null && widget.showControls)
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                if (_controller.value.isPlaying) {
                  _controller.pause();
                } else {
                  _controller.play();
                }
              },
              child: const SizedBox.expand(),
            ),
          ),
        if (!_loading && _error == null && widget.showControls)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: VideoProgressIndicator(
              _controller,
              allowScrubbing: true,
              colors: const VideoProgressColors(playedColor: Colors.blue),
            ),
          ),
      ],
    );
  }
}
