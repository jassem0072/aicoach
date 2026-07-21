import 'dart:async';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';

/// Web implementation of [VideoPlayerView].
///
/// The browser <video> element cannot attach a Bearer token, so we fetch the
/// JWT-protected stream ourselves with an XMLHttpRequest and expose it as a
/// blob: URL, then point the (single, stable) <video> element at it.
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
  late String _viewId;
  final html.VideoElement _videoElement = html.VideoElement();
  bool _loading = true;
  String? _error;
  String? _objectUrl;

  @override
  void initState() {
    super.initState();
    _viewId =
        'vpv-${widget.sourceUrl.hashCode}-${DateTime.now().millisecondsSinceEpoch}';

    _videoElement
      ..controls = widget.showControls
      ..autoplay = widget.autoplay
      ..muted = widget.muted
      ..preload = 'auto'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.backgroundColor = '#000000';

    // Register a single, stable HTML video element instance so we can set its
    // src asynchronously once the authenticated blob URL has been fetched.
    ui_web.platformViewRegistry.registerViewFactory(
      _viewId,
      (int viewId) => _videoElement,
    );

    _load();
  }

  Future<void> _load() async {
    try {
      final req = html.HttpRequest();
      req.open('GET', widget.sourceUrl);
      widget.headers.forEach((k, v) => req.setRequestHeader(k, v));
      req.responseType = 'blob';

      final completer = Completer<void>();
      req.onLoad.listen((_) {
        if (req.status == 200) {
          final blob = req.response as html.Blob;
          _objectUrl = html.Url.createObjectUrlFromBlob(blob);
          _videoElement.src = _objectUrl!;
          _videoElement.load();
          if (widget.autoplay) {
            _videoElement.play().catchError((_) {});
          }
        } else {
          _error = 'Unable to load video';
        }
        completer.complete();
      });
      req.onError.listen((_) {
        _error = 'Unable to load video';
        completer.complete();
      });
      req.send();
      await completer.future;
    } catch (e) {
      _error = 'Unable to load video';
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _load();
  }

  @override
  void dispose() {
    if (_objectUrl != null) {
      html.Url.revokeObjectUrl(_objectUrl!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        HtmlElementView(viewType: _viewId),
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
      ],
    );
  }
}
