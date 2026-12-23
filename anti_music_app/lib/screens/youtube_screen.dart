// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/models.dart';
import '../services/player_service.dart';
import '../services/youtube_service.dart';

class YouTubeScreen extends StatefulWidget {
  final PlayerService player;
  final bool isDesktop;

  const YouTubeScreen({
    super.key,
    required this.player,
    this.isDesktop = false,
  });

  @override
  State<YouTubeScreen> createState() => _YouTubeScreenState();
}

class _YouTubeScreenState extends State<YouTubeScreen> {
  final TextEditingController _urlCtrl = TextEditingController();
  List<YouTubeEntry> _saved = [];
  YouTubeEntry? _active;
  bool _loading = false;
  String? _error;

  WebViewController? _webCtrl;

  bool get _supportsInAppWebView =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    _saved = List.of(widget.player.storage.loadYouTubeEntries());
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  String _embedHtml(String videoId) => '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    html, body { margin: 0; padding: 0; background: #000; width: 100%; height: 100%; overflow: hidden; }
    iframe { width: 100%; height: 100%; border: 0; }
  </style>
</head>
<body>
  <iframe
    src="https://www.youtube-nocookie.com/embed/$videoId?autoplay=1&rel=0&playsinline=1"
    title="YouTube video player"
    allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
    allowfullscreen>
  </iframe>
</body>
</html>
''';

  Future<void> _addAndPlay() async {
    final input = _urlCtrl.text.trim();
    if (input.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entry = await YouTubeService.resolve(input);
      _saved.removeWhere((e) => e.videoId == entry.videoId);
      _saved.insert(0, entry);
      await widget.player.storage.saveYouTubeEntries(_saved);
      _urlCtrl.clear();
      if (!mounted) return;
      setState(() => _loading = false);
      await _selectEntry(entry);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is FormatException ? e.message : '$e';
        _loading = false;
      });
    }
  }

  Future<void> _selectEntry(YouTubeEntry entry) async {
    await widget.player.pauseForExternalPlayback();
    setState(() {
      _active = entry;
      _error = null;
    });
    if (_supportsInAppWebView) {
      final ctrl = _webCtrl ??
          (WebViewController()
            ..setJavaScriptMode(JavaScriptMode.unrestricted)
            ..setBackgroundColor(Colors.black));
      _webCtrl = ctrl;
      await ctrl.loadHtmlString(
        _embedHtml(entry.videoId),
        baseUrl: 'https://www.youtube-nocookie.com',
      );
      if (mounted) setState(() {});
    }
  }

  Future<void> _removeEntry(YouTubeEntry entry) async {
    _saved.removeWhere((e) => e.videoId == entry.videoId);
    if (_active?.videoId == entry.videoId) {
      _active = null;
    }
    await widget.player.storage.saveYouTubeEntries(_saved);
    if (mounted) setState(() {});
  }

  Future<void> _openExternal(String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      setState(() => _error = 'Could not open $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        widget.isDesktop ? 28 : 16,
        widget.isDesktop ? 28 : 54,
        widget.isDesktop ? 28 : 16,
        widget.isDesktop ? 28 : 104,
      ),
      children: [
        const Text(
          'YouTube',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Paste any YouTube or YouTube Music link to play via YouTube\'s official embed player.',
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _urlCtrl,
                onSubmitted: (_) => unawaited(_addAndPlay()),
                decoration: const InputDecoration(
                  hintText: 'https://youtu.be/... or music.youtube.com/watch?v=...',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFA2D48),
                  foregroundColor: Colors.white,
                ),
                onPressed: _loading ? null : _addAndPlay,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded),
                label: const Text('Play'),
              ),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 12),
            ),
          ),
        ],
        const SizedBox(height: 20),
        if (_active != null) _buildActivePlayer(_active!),
        if (_active != null) const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Saved YouTube Links',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              '${_saved.length}',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.55)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_saved.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF14141C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.smart_display_rounded,
                  size: 40,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
                const SizedBox(height: 10),
                Text(
                  'No saved YouTube links yet.\nPaste any song or video link above to save and play it here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          )
        else
          ..._saved.map((entry) {
            final selected = _active?.videoId == entry.videoId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: selected
                    ? const Color(0xFFFA2D48).withValues(alpha: 0.16)
                    : const Color(0xFF14141C),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    entry.thumbnailUrl,
                    width: 68,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 68,
                      height: 44,
                      color: Colors.white.withValues(alpha: 0.1),
                      child: const Icon(Icons.smart_display_rounded),
                    ),
                  ),
                ),
                title: Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? const Color(0xFFFA2D48) : Colors.white,
                  ),
                ),
                subtitle: Text(
                  entry.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Open in YouTube Music',
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      onPressed: () => unawaited(_openExternal(entry.musicUrl)),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                      onPressed: () => unawaited(_removeEntry(entry)),
                    ),
                  ],
                ),
                onTap: () => unawaited(_selectEntry(entry)),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildActivePlayer(YouTubeEntry entry) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: _supportsInAppWebView && _webCtrl != null
                ? WebViewWidget(controller: _webCtrl!)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        entry.thumbnailUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Colors.black),
                      ),
                      ColoredBox(
                        color: Colors.black.withValues(alpha: 0.45),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFFA2D48),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 14,
                                ),
                              ),
                              onPressed: () =>
                                  unawaited(_openExternal(entry.embedUrl)),
                              icon: const Icon(Icons.play_arrow_rounded, size: 24),
                              label: const Text('Play Official Embed'),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Opens YouTube\'s official player in your browser on Windows',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.author,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => unawaited(_openExternal(entry.musicUrl)),
                  icon: const Icon(Icons.music_note_rounded, size: 16),
                  label: const Text('YT Music'),
                ),
                TextButton.icon(
                  onPressed: () => unawaited(_openExternal(entry.watchUrl)),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('YouTube'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
