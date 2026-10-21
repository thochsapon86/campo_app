import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../core/utils/media_message_content.dart';

/// Displays an uploaded image/GIF or a tap-to-play video attachment.
class RemoteMediaView extends StatelessWidget {
  const RemoteMediaView({super.key, required this.attachment});

  final MessageAttachment attachment;

  @override
  Widget build(BuildContext context) {
    if (attachment.kind == 'video') {
      return _RemoteVideo(url: attachment.url);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        attachment.url,
        width: 200,
        height: 150,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
      ),
    );
  }
}

class _RemoteVideo extends StatefulWidget {
  const _RemoteVideo({required this.url});

  final String url;

  @override
  State<_RemoteVideo> createState() => _RemoteVideoState();
}

class _RemoteVideoState extends State<_RemoteVideo> {
  late final VideoPlayerController _controller = VideoPlayerController.networkUrl(
    Uri.parse(widget.url),
  );
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const Icon(Icons.video_file_outlined);
    if (!_controller.value.isInitialized) {
      return const SizedBox(
        width: 200,
        height: 124,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final ratio = _controller.value.aspectRatio;
    return SizedBox(
      width: 200,
      child: AspectRatio(
        aspectRatio: ratio > 0 ? ratio : 16 / 9,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_controller),
            IconButton.filledTonal(
              onPressed: () => setState(() {
                _controller.value.isPlaying
                    ? _controller.pause()
                    : _controller.play();
              }),
              icon: Icon(
                _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
