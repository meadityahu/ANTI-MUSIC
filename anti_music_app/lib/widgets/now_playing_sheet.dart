// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/player_service.dart';
import 'animated_artwork_background.dart';
import 'artwork_tile.dart';

class NowPlayingSheet extends StatefulWidget {
  final PlayerService player;

  const NowPlayingSheet({super.key, required this.player});

  static Future<void> show(BuildContext context, PlayerService player) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => NowPlayingSheet(player: player),
        transitionsBuilder: (_, animation, _, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curve),
            child: child,
          );
        },
      ),
    );
  }

  @override
  State<NowPlayingSheet> createState() => _NowPlayingSheetState();
}

enum _SecondaryTab { lyrics, queue }

class _NowPlayingSheetState extends State<NowPlayingSheet> {
  final ScrollController _lyricsScroll = ScrollController();
  bool _showLyricsOnPhone = false;
  _SecondaryTab _tab = _SecondaryTab.lyrics;
  int _lastActiveLyric = -1;

  @override
  void initState() {
    super.initState();
    widget.player.addListener(_onPlayerUpdate);
  }

  @override
  void dispose() {
    widget.player.removeListener(_onPlayerUpdate);
    _lyricsScroll.dispose();
    super.dispose();
  }

  void _onPlayerUpdate() {
    if (!mounted) return;
    final active = _findActiveLyricIndex(
      widget.player.lyrics,
      widget.player.position,
    );
    if (active != _lastActiveLyric && active >= 0) {
      _lastActiveLyric = active;
      if (_lyricsScroll.hasClients && !widget.player.settings.reduceMotion) {
        final target = (active * 76.0 - 120.0).clamp(
          0.0,
          _lyricsScroll.position.maxScrollExtent,
        );
        _lyricsScroll.animateTo(
          target,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
    }
    setState(() {});
  }

  int _findActiveLyricIndex(List<LyricLine> lines, Duration pos) {
    if (lines.isEmpty) return -1;
    var active = -1;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].timestamp <= pos) {
        active = i;
      } else {
        break;
      }
    }
    return active < 0 ? 0 : active;
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    final track = player.currentTrack;
    if (track == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF09090D),
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 820;

    return Scaffold(
      backgroundColor: const Color(0xFF09090D),
      body: AnimatedArtworkBackground(
        palette: track.palette,
        animate: player.isPlaying && !player.settings.reduceMotion,
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close player',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            player.isDemoMode ? 'DEMO PREVIEW' : 'PLAYING FROM SERVER',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.album,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isWide)
                      IconButton(
                        tooltip: _showLyricsOnPhone ? 'Artwork' : 'Lyrics & Queue',
                        onPressed: () => setState(
                          () => _showLyricsOnPhone = !_showLyricsOnPhone,
                        ),
                        icon: Icon(
                          _showLyricsOnPhone
                              ? Icons.album_rounded
                              : Icons.lyrics_rounded,
                        ),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: isWide
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 440),
                                  child: _buildArtworkAndControls(track, player, compact: false),
                                ),
                              ),
                            ),
                            const SizedBox(width: 40),
                            Expanded(
                              flex: 6,
                              child: _buildSecondaryPane(player),
                            ),
                          ],
                        ),
                      )
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: _showLyricsOnPhone
                            ? Padding(
                                key: const ValueKey('lyrics'),
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: _buildSecondaryPane(player),
                              )
                            : SingleChildScrollView(
                                key: const ValueKey('artwork'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                child: _buildArtworkAndControls(
                                  track,
                                  player,
                                  compact: true,
                                ),
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArtworkAndControls(
    Track track,
    PlayerService player, {
    required bool compact,
  }) {
    final screenW = MediaQuery.of(context).size.width;
    final artSize = compact ? (screenW - 56).clamp(220.0, 380.0) : 320.0;
    final maxMs = player.duration.inMilliseconds > 0
        ? player.duration.inMilliseconds.toDouble()
        : 1.0;
    final curMs = player.position.inMilliseconds.toDouble().clamp(0.0, maxMs);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedScale(
          scale: player.isPlaying ? 1.0 : 0.92,
          duration: Duration(milliseconds: player.settings.reduceMotion ? 0 : 280),
          curve: Curves.easeOutCubic,
          child: ArtworkTile(
            imageUrl: player.coverArtUrl(track.coverArtId, size: 900),
            palette: track.palette,
            size: artSize,
            borderRadius: 20,
            label: track.album,
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.48),
                blurRadius: 36,
                offset: const Offset(0, 18),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 28 : 24),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: player.isStarred(track) ? 'Remove favorite' : 'Favorite',
              onPressed: () => player.toggleStar(track),
              icon: Icon(
                player.isStarred(track)
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: player.isStarred(track)
                    ? const Color(0xFFFA2D48)
                    : Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (player.settings.showLosslessBadges)
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.graphic_eq_rounded, size: 13, color: Colors.white),
                  const SizedBox(width: 5),
                  Text(
                    track.qualityBadge,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white.withValues(alpha: 0.24),
            thumbColor: Colors.white,
          ),
          child: Slider(
            value: curMs,
            max: maxMs,
            onChanged: (v) => player.seek(Duration(milliseconds: v.round())),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatDuration(player.position),
                style: TextStyle(
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: Colors.white.withValues(alpha: 0.68),
                ),
              ),
              Text(
                '-${formatDuration(player.duration - player.position)}',
                style: TextStyle(
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: Colors.white.withValues(alpha: 0.68),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Shuffle',
              onPressed: player.toggleShuffle,
              icon: Icon(
                Icons.shuffle_rounded,
                color: player.shuffle
                    ? const Color(0xFFFA2D48)
                    : Colors.white.withValues(alpha: 0.72),
              ),
            ),
            IconButton(
              tooltip: 'Previous',
              onPressed: player.previous,
              icon: const Icon(Icons.skip_previous_rounded, size: 38),
            ),
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              child: IconButton(
                tooltip: player.isPlaying ? 'Pause' : 'Play',
                onPressed: player.togglePlayPause,
                icon: player.isBuffering
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.black,
                        ),
                      )
                    : Icon(
                        player.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 38,
                        color: const Color(0xFF09090D),
                      ),
              ),
            ),
            IconButton(
              tooltip: 'Next',
              onPressed: player.next,
              icon: const Icon(Icons.skip_next_rounded, size: 38),
            ),
            IconButton(
              tooltip: 'Repeat mode',
              onPressed: player.cyclePlaybackRepeatMode,
              icon: Icon(
                player.repeatMode == PlaybackRepeatMode.one
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                color: player.repeatMode != PlaybackRepeatMode.off
                    ? const Color(0xFFFA2D48)
                    : Colors.white.withValues(alpha: 0.72),
              ),
            ),
          ],
        ),
        if (player.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            player.errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFF8A8A), fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _buildSecondaryPane(PlayerService player) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _pillButton(
              label: 'Lyrics',
              icon: Icons.lyrics_rounded,
              selected: _tab == _SecondaryTab.lyrics,
              onTap: () => setState(() => _tab = _SecondaryTab.lyrics),
            ),
            const SizedBox(width: 8),
            _pillButton(
              label: 'Queue (${player.queue.length})',
              icon: Icons.queue_music_rounded,
              selected: _tab == _SecondaryTab.queue,
              onTap: () => setState(() => _tab = _SecondaryTab.queue),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: _tab == _SecondaryTab.lyrics
              ? _buildLyricsView(player)
              : _buildQueueView(player),
        ),
      ],
    );
  }

  Widget _pillButton({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected
              ? Colors.white.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.08),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLyricsView(PlayerService player) {
    if (player.loadingLyrics) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    if (player.lyrics.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.music_note_rounded,
              size: 48,
              color: Colors.white.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 12),
            Text(
              'No synchronized lyrics found for this track.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65)),
            ),
          ],
        ),
      );
    }

    final activeIdx = _findActiveLyricIndex(player.lyrics, player.position);

    return ListView.builder(
      controller: _lyricsScroll,
      padding: const EdgeInsets.only(top: 12, bottom: 120),
      itemCount: player.lyrics.length,
      itemBuilder: (context, idx) {
        final line = player.lyrics[idx];
        final isActive = idx == activeIdx;
        final isPast = idx < activeIdx;

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: line.timestamp > Duration.zero || idx == 0
              ? () => player.seek(line.timestamp)
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isActive && line.words.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: line.words.map((word) {
                      final reached = player.position >= word.start;
                      return AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 140),
                        style: TextStyle(
                          fontSize: 24,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: reached
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.42),
                        ),
                        child: Text(word.text),
                      );
                    }).toList(),
                  )
                else
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 220),
                    style: TextStyle(
                      fontSize: isActive ? 24 : 20,
                      height: 1.3,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                      color: isActive
                          ? Colors.white
                          : isPast
                              ? Colors.white.withValues(alpha: 0.42)
                              : Colors.white.withValues(alpha: 0.34),
                    ),
                    child: Text(line.text),
                  ),
                if (player.settings.showTranslation &&
                    line.translation != null &&
                    line.translation!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    line.translation!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isActive
                          ? Colors.white.withValues(alpha: 0.78)
                          : Colors.white.withValues(alpha: 0.32),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQueueView(PlayerService player) {
    return Column(
      children: [
        if (player.queue.length > 1)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: player.clearUpcoming,
              child: const Text('Clear upcoming'),
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: player.queue.length,
            itemBuilder: (context, idx) {
              final item = player.queue[idx];
              final isCurrent = idx == player.currentIndex;
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                tileColor: isCurrent
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.transparent,
                leading: ArtworkTile(
                  imageUrl: player.coverArtUrl(item.coverArtId, size: 120),
                  palette: item.palette,
                  size: 44,
                  borderRadius: 8,
                ),
                title: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: isCurrent ? const Color(0xFFFA2D48) : Colors.white,
                  ),
                ),
                subtitle: Text(
                  item.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.62)),
                ),
                trailing: isCurrent
                    ? const Icon(Icons.graphic_eq_rounded, color: Color(0xFFFA2D48))
                    : IconButton(
                        tooltip: 'Remove from queue',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        onPressed: () => player.removeFromQueue(idx),
                      ),
                onTap: () => player.jumpToQueueIndex(idx),
              );
            },
          ),
        ),
      ],
    );
  }
}
