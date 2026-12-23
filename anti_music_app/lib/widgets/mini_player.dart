// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../services/player_service.dart';
import 'artwork_tile.dart';

class MiniPlayer extends StatelessWidget {
  final PlayerService player;
  final VoidCallback onExpand;
  final bool isDesktop;

  const MiniPlayer({
    super.key,
    required this.player,
    required this.onExpand,
    this.isDesktop = false,
  });

  @override
  Widget build(BuildContext context) {
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final progress = player.duration.inMilliseconds > 0
        ? (player.position.inMilliseconds / player.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    final artUrl = player.coverArtUrl(track.coverArtId, size: 160);

    final inner = ClipRRect(
      borderRadius: BorderRadius.circular(isDesktop ? 0 : 18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF16161F).withValues(alpha: 0.86),
            border: isDesktop
                ? Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  )
                : Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
            borderRadius: BorderRadius.circular(isDesktop ? 0 : 18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Thin live progress bar along the top edge
              LinearProgressIndicator(
                value: progress,
                minHeight: 2.2,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFA2D48)),
              ),
              InkWell(
                onTap: onExpand,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 20 : 12,
                    vertical: isDesktop ? 10 : 8,
                  ),
                  child: Row(
                    children: [
                      ArtworkTile(
                        imageUrl: artUrl,
                        palette: track.palette,
                        size: isDesktop ? 48 : 44,
                        borderRadius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: isDesktop ? 3 : 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${track.artist} · ${track.album}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isDesktop) ...[
                        const SizedBox(width: 12),
                        Text(
                          '${formatDuration(player.position)} / ${formatDuration(player.duration)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          tooltip: 'Previous',
                          onPressed: player.previous,
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                      ],
                      IconButton(
                        tooltip: player.isPlaying ? 'Pause' : 'Play',
                        onPressed: player.togglePlayPause,
                        icon: player.isBuffering
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                player.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: isDesktop ? 32 : 28,
                              ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        onPressed: player.next,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                      if (isDesktop) ...[
                        const SizedBox(width: 12),
                        Icon(
                          player.volume == 0
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                        SizedBox(
                          width: 110,
                          child: Slider(
                            value: player.volume,
                            onChanged: player.setVolume,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (isDesktop) return inner;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: inner,
    );
  }
}
