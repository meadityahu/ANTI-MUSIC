// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/demo_catalog.dart';
import '../services/player_service.dart';
import '../widgets/animated_artwork_background.dart';
import '../widgets/artwork_tile.dart';

class AlbumDetailScreen extends StatefulWidget {
  final Album album;
  final PlayerService player;

  const AlbumDetailScreen({
    super.key,
    required this.album,
    required this.player,
  });

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  Album? _loaded;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.player.isDemoMode) {
      setState(() {
        _loaded = DemoCatalog.findAlbum(widget.album.id) ?? widget.album;
        _loading = false;
      });
      return;
    }
    if (widget.player.isLocalMode || widget.player.client == null) {
      setState(() {
        _loaded = widget.album;
        _loading = false;
      });
      return;
    }
    try {
      final fetched = await widget.player.client!.getAlbum(widget.album.id);
      if (mounted) {
        setState(() {
          _loaded = fetched;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loaded = widget.album;
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final album = _loaded ?? widget.album;
    final artUrl = widget.player.coverArtUrl(album.coverArtId, size: 700);
    final isWide = MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      backgroundColor: const Color(0xFF09090D),
      body: AnimatedArtworkBackground(
        palette: album.palette,
        animate: false,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              pinned: true,
              title: Text(album.name),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 40 : 20,
                  vertical: 16,
                ),
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          ArtworkTile(
                            imageUrl: artUrl,
                            palette: album.palette,
                            size: 220,
                            borderRadius: 18,
                            label: album.name,
                            shadows: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          const SizedBox(width: 28),
                          Expanded(child: _headerMeta(album)),
                        ],
                      )
                    : Column(
                        children: [
                          ArtworkTile(
                            imageUrl: artUrl,
                            palette: album.palette,
                            size: 220,
                            borderRadius: 18,
                            label: album.name,
                            shadows: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _headerMeta(album, centered: true),
                        ],
                      ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && album.tracks.isEmpty)
              SliverFillRemaining(
                child: Center(child: Text(_error!)),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  isWide ? 36 : 12,
                  8,
                  isWide ? 36 : 12,
                  120,
                ),
                sliver: SliverList.separated(
                  itemCount: album.tracks.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    indent: 56,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  itemBuilder: (context, idx) {
                    final track = album.tracks[idx];
                    final isCurrent = widget.player.currentTrack?.id == track.id;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: SizedBox(
                        width: 32,
                        child: Center(
                          child: isCurrent
                              ? const Icon(
                                  Icons.graphic_eq_rounded,
                                  color: Color(0xFFFA2D48),
                                )
                              : Text(
                                  '${track.trackNumber ?? (idx + 1)}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                          color: isCurrent
                              ? const Color(0xFFFA2D48)
                              : Colors.white,
                        ),
                      ),
                      subtitle: widget.player.settings.showLosslessBadges
                          ? Text(
                              '${track.artist} · ${track.qualityBadge}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            )
                          : null,
                      trailing: Text(
                        formatDuration(Duration(seconds: track.durationSeconds)),
                        style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                      ),
                      onTap: () => widget.player.playQueue(
                        album.tracks,
                        startIndex: idx,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _headerMeta(Album album, {bool centered = false}) {
    final cross =
        centered ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final align = centered ? TextAlign.center : TextAlign.start;
    final subtitleParts = <String>[
      if (album.genre != null && album.genre!.isNotEmpty) album.genre!,
      if (album.year != null && album.year! > 0) '${album.year}',
      '${album.tracks.isNotEmpty ? album.tracks.length : album.songCount} songs',
    ];

    return Column(
      crossAxisAlignment: cross,
      children: [
        Text(
          album.name,
          textAlign: align,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          album.artist,
          textAlign: align,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFFFA2D48),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitleParts.join(' · '),
          textAlign: align,
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFA2D48),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              ),
              onPressed: album.tracks.isEmpty
                  ? null
                  : () => widget.player.playQueue(album.tracks),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play'),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              ),
              onPressed: album.tracks.isEmpty
                  ? null
                  : () => widget.player.playQueue(
                        album.tracks,
                        shuffleStart: true,
                      ),
              icon: const Icon(Icons.shuffle_rounded),
              label: const Text('Shuffle'),
            ),
          ],
        ),
      ],
    );
  }
}
