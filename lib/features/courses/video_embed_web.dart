import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class VideoEmbed extends StatefulWidget {
  final String url;

  const VideoEmbed({super.key, required this.url});

  @override
  State<VideoEmbed> createState() => _VideoEmbedState();
}

class _VideoEmbedState extends State<VideoEmbed> {
  late final String _viewType =
      'video-embed-${DateTime.now().microsecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int id) {
      final iframe = web.HTMLIFrameElement()
        ..src = widget.url
        ..allowFullscreen = true
        ..allow = 'autoplay; fullscreen; picture-in-picture; encrypted-media';

      iframe.style
        ..border = 'none'
        ..width = '100%'
        ..height = '100%';

      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: HtmlElementView(viewType: _viewType),
      ),
    );
  }
}
