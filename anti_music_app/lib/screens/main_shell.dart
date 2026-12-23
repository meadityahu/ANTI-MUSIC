// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/demo_catalog.dart';
import '../services/local_library_service.dart';
import '../services/player_service.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/mini_player.dart';
import '../widgets/now_playing_sheet.dart';
import 'album_detail_screen.dart';
import 'server_setup_screen.dart';
import 'youtube_screen.dart';

class MainShell extends StatefulWidget {
  final PlayerService player;

  const MainShell({super.key, required this.player});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _navIndex = 0;
  int _libraryTab = 0;

  List<Album> _newestAlbums = [];
  List<Album> _randomAlbums = [];
  List<Track> _quickPicks = [];
  List<Artist> _artists = [];
  List<Playlist> _playlists = [];
  List<Track> _starred = [];
  bool _loadingLibrary = true;
  String? _loadError;

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  bool _searching = false;
  List<Track> _searchSongs = [];
  List<Album> _searchAlbums = [];
  List<Artist> _searchArtists = [];

  @override
  void initState() {
    super.initState();
    widget.player.addListener(_onPlayerChanged);
    unawaited(_refreshLibrary());
  }

  @override
  void dispose() {
    widget.player.removeListener(_onPlayerChanged);
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onPlayerChanged() {
    if (!mounted) return;
    if (widget.player.isLocalMode) {
      final tracks = widget.player.localTracks;
      _quickPicks = tracks;
      _newestAlbums = LocalLibraryService.groupAlbums(tracks);
      _randomAlbums = _newestAlbums.reversed.toList();
      _artists = LocalLibraryService.groupArtists(tracks);
      _starred = tracks.where((t) => widget.player.isStarred(t)).toList();
    }
    setState(() {});
  }

  Future<void> _refreshLibrary() async {
    setState(() {
      _loadingLibrary = true;
      _loadError = null;
    });

    if (widget.player.isLocalMode) {
      await widget.player.reloadLocalLibrary();
      final tracks = widget.player.localTracks;
      if (!mounted) return;
      setState(() {
        _quickPicks = tracks;
        _newestAlbums = LocalLibraryService.groupAlbums(tracks);
        _randomAlbums = _newestAlbums.reversed.toList();
        _artists = LocalLibraryService.groupArtists(tracks);
        _playlists = const [];
        _starred = tracks.where((t) => widget.player.isStarred(t)).toList();
        _loadingLibrary = false;
      });
      return;
    }

    if (widget.player.isDemoMode) {
      setState(() {
        _newestAlbums = DemoCatalog.albums;
        _randomAlbums = DemoCatalog.albums.reversed.toList();
        _quickPicks = DemoCatalog.allTracks;
        _artists = DemoCatalog.artists;
        _playlists = DemoCatalog.playlists;
        _starred = DemoCatalog.allTracks
            .where((t) => widget.player.isStarred(t))
            .toList();
        _loadingLibrary = false;
      });
      return;
    }

    final client = widget.player.client;
    if (client == null) {
      setState(() => _loadingLibrary = false);
      return;
    }

    try {
      final results = await Future.wait([
        client.getAlbumList(type: 'newest', size: 16),
        client.getAlbumList(type: 'random', size: 16),
        client.getRandomSongs(size: 12),
        client.getArtists(),
        client.getPlaylists(),
        client.getStarredSongs(),
      ]);
      if (!mounted) return;
      setState(() {
        _newestAlbums = results[0] as List<Album>;
        _randomAlbums = results[1] as List<Album>;
        _quickPicks = results[2] as List<Track>;
        _artists = results[3] as List<Artist>;
        _playlists = results[4] as List<Playlist>;
        _starred = results[5] as List<Track>;
        _loadingLibrary = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = '$e';
        _loadingLibrary = false;
      });
    }
  }

  Future<void> _pickLocalFiles() async {
    try {
      final picked = await FilePicker.pickFiles(
        dialogTitle: 'Select audio files',
        type: FileType.custom,
        allowedExtensions: LocalLibraryService.supportedExtensions.toList(),
      );
      if (picked.isEmpty) return;
      final paths = picked
          .map((f) => f.path)
          .whereType<String>()
          .where((p) => p.isNotEmpty)
          .toList();
      if (paths.isEmpty) return;
      final added = await widget.player.addLocalFiles(paths);
      await _refreshLibrary();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added $added local audio file(s).')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick files: $e')),
        );
      }
    }
  }

  Future<void> _pickLocalFolder() async {
    try {
      final uri = await FilePicker.pickDirectory(
        dialogTitle: 'Select music folder',
      );
      if (uri == null) return;
      if (uri.scheme != 'file') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'On Android, use "Add Files" to pick songs directly from storage.',
              ),
            ),
          );
        }
        return;
      }
      final dirPath = uri.toFilePath();
      await widget.player.addLocalFolder(dirPath);
      await _refreshLibrary();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Scanning folder complete — ${widget.player.localTracks.length} track(s) found.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick folder: $e')),
        );
      }
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final q = value.trim();
    if (q.isEmpty) {
      setState(() {
        _searchSongs = [];
        _searchAlbums = [];
        _searchArtists = [];
        _searching = false;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 280), () async {
      if (!mounted) return;
      setState(() => _searching = true);

      if (widget.player.isDemoMode || widget.player.isLocalMode) {
        final low = q.toLowerCase();
        final allTracks = widget.player.isLocalMode
            ? widget.player.localTracks
            : DemoCatalog.allTracks;
        final allAlbums = widget.player.isLocalMode
            ? _newestAlbums
            : DemoCatalog.albums;
        final allArtists = widget.player.isLocalMode
            ? _artists
            : DemoCatalog.artists;
        setState(() {
          _searchSongs = allTracks
              .where((t) =>
                  t.title.toLowerCase().contains(low) ||
                  t.artist.toLowerCase().contains(low) ||
                  t.album.toLowerCase().contains(low))
              .toList();
          _searchAlbums = allAlbums
              .where((a) =>
                  a.name.toLowerCase().contains(low) ||
                  a.artist.toLowerCase().contains(low))
              .toList();
          _searchArtists = allArtists
              .where((a) => a.name.toLowerCase().contains(low))
              .toList();
          _searching = false;
        });
        return;
      }

      try {
        final res = await widget.player.client!.search(q);
        if (!mounted) return;
        setState(() {
          _searchSongs = res.songs;
          _searchAlbums = res.albums;
          _searchArtists = res.artists;
          _searching = false;
        });
      } catch (_) {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  void _openAlbum(Album album) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlbumDetailScreen(
          album: album,
          player: widget.player,
        ),
      ),
    );
  }

  void _openNowPlaying() {
    NowPlayingSheet.show(context, widget.player);
  }

  String get _modeLabel {
    if (widget.player.isLocalMode) return 'Local Music';
    if (widget.player.isDemoMode) return 'Demo Library';
    return widget.player.serverConfig?.username ?? 'Connected';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 820;

    final pages = [
      _buildHomeTab(isDesktop),
      _buildLibraryTab(isDesktop),
      YouTubeScreen(player: widget.player, isDesktop: isDesktop),
      _buildSearchTab(isDesktop),
      _buildSettingsTab(),
    ];

    if (isDesktop) {
      return Scaffold(
        backgroundColor: const Color(0xFF09090D),
        body: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 228,
                    decoration: BoxDecoration(
                      color: const Color(0xFF101016),
                      border: Border(
                        right: BorderSide(
                          color: Colors.white.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 22, 16, 18),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFFA2D48),
                                        Color(0xFF9333EA),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.graphic_eq_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'ANTI MUSIC',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      letterSpacing: 0.9,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _sidebarItem(0, Icons.home_rounded, 'Home'),
                          _sidebarItem(
                            1,
                            Icons.library_music_rounded,
                            'Library',
                          ),
                          _sidebarItem(
                            2,
                            Icons.smart_display_rounded,
                            'YouTube',
                          ),
                          _sidebarItem(3, Icons.search_rounded, 'Search'),
                          _sidebarItem(4, Icons.settings_rounded, 'Settings'),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    widget.player.isLocalMode
                                        ? Icons.folder_rounded
                                        : widget.player.isDemoMode
                                            ? Icons.auto_awesome_rounded
                                            : Icons.cloud_done_rounded,
                                    size: 16,
                                    color: const Color(0xFFFA2D48),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _modeLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color:
                                            Colors.white.withValues(alpha: 0.72),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: pages[_navIndex]),
                ],
              ),
            ),
            MiniPlayer(
              player: widget.player,
              onExpand: _openNowPlaying,
              isDesktop: true,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF09090D),
      body: Stack(
        children: [
          Positioned.fill(child: pages[_navIndex]),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MiniPlayer(
              player: widget.player,
              onExpand: _openNowPlaying,
              isDesktop: false,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101016),
        indicatorColor: const Color(0xFFFA2D48).withValues(alpha: 0.2),
        selectedIndex: _navIndex,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Color(0xFFFA2D48)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            selectedIcon: Icon(
              Icons.library_music_rounded,
              color: Color(0xFFFA2D48),
            ),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_display_outlined),
            selectedIcon: Icon(
              Icons.smart_display_rounded,
              color: Color(0xFFFA2D48),
            ),
            label: 'YouTube',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search_rounded, color: Color(0xFFFA2D48)),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(
              Icons.settings_rounded,
              color: Color(0xFFFA2D48),
            ),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(int idx, IconData icon, String label) {
    final selected = _navIndex == idx;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _navIndex = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected
                ? const Color(0xFFFA2D48).withValues(alpha: 0.16)
                : Colors.transparent,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected
                    ? const Color(0xFFFA2D48)
                    : Colors.white.withValues(alpha: 0.68),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeTab(bool isDesktop) {
    if (_loadingLibrary) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48),
              const SizedBox(height: 12),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _refreshLibrary,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshLibrary,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          isDesktop ? 28 : 16,
          isDesktop ? 28 : 54,
          isDesktop ? 28 : 16,
          isDesktop ? 28 : 104,
        ),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text(
                'Listen Now',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              if (widget.player.isLocalMode)
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _pickLocalFiles,
                      icon: const Icon(Icons.audio_file_rounded, size: 18),
                      label: const Text('Add Files'),
                    ),
                    if (isDesktop)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFA2D48),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _pickLocalFolder,
                        icon: const Icon(Icons.create_new_folder_rounded,
                            size: 18),
                        label: const Text('Add Folder'),
                      ),
                  ],
                )
              else if (widget.player.isDemoMode)
                ActionChip(
                  avatar: const Icon(
                    Icons.folder_open_rounded,
                    size: 16,
                    color: Color(0xFFFA2D48),
                  ),
                  label: const Text('Switch Source'),
                  onPressed: _openServerSetup,
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (widget.player.isLocalMode && _quickPicks.isEmpty)
            _buildLocalEmptyState(isDesktop)
          else ...[
            if (_newestAlbums.isNotEmpty) _buildHeroCard(_newestAlbums.first),
            const SizedBox(height: 28),
            _sectionTitle(
              widget.player.isLocalMode ? 'Local Albums' : 'Recently Added',
            ),
            const SizedBox(height: 12),
            _albumShelf(_newestAlbums),
            const SizedBox(height: 28),
            _sectionTitle(
              widget.player.isLocalMode ? 'Your Songs' : 'Quick Picks',
            ),
            const SizedBox(height: 8),
            ..._quickPicks.take(8).map((t) => _trackRow(t, _quickPicks)),
            if (_randomAlbums.length > 1) ...[
              const SizedBox(height: 28),
              _sectionTitle('Rediscover'),
              const SizedBox(height: 12),
              _albumShelf(_randomAlbums),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildLocalEmptyState(bool isDesktop) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFFA2D48).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.library_music_rounded,
              size: 32,
              color: Color(0xFFFA2D48),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Add Your Local Music',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Play MP3, FLAC, M4A, WAV, AAC, OGG, or OPUS files directly from your device — no server needed. Optional .lrc files next to your songs load synced lyrics automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFA2D48),
                  foregroundColor: Colors.white,
                ),
                onPressed: _pickLocalFiles,
                icon: const Icon(Icons.audio_file_rounded),
                label: const Text('Add Audio Files'),
              ),
              if (isDesktop)
                FilledButton.tonalIcon(
                  onPressed: _pickLocalFolder,
                  icon: const Icon(Icons.create_new_folder_rounded),
                  label: const Text('Add Music Folder'),
                ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _navIndex = 2),
                icon: const Icon(Icons.smart_display_rounded),
                label: const Text('Open YouTube Tab'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(Album album) {
    final artUrl = widget.player.coverArtUrl(album.coverArtId, size: 600);
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => _openAlbum(album),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              album.palette[0].withValues(alpha: 0.72),
              album.palette[1].withValues(alpha: 0.65),
              const Color(0xFF14141C),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          children: [
            ArtworkTile(
              imageUrl: artUrl,
              palette: album.palette,
              size: 108,
              borderRadius: 16,
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.player.isLocalMode
                        ? 'LOCAL COLLECTION'
                        : widget.player.isDemoMode
                            ? 'FEATURED DEMO ALBUM'
                            : 'NEW IN YOUR LIBRARY',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    album.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    album.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF09090D),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () {
                      final full = widget.player.isDemoMode
                          ? (DemoCatalog.findAlbum(album.id) ?? album)
                          : album;
                      if (full.tracks.isNotEmpty) {
                        widget.player.playQueue(full.tracks);
                      } else {
                        _openAlbum(album);
                      }
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('Play'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _albumShelf(List<Album> albums) {
    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: albums.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, idx) {
          final album = albums[idx];
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openAlbum(album),
            child: SizedBox(
              width: 152,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ArtworkTile(
                    imageUrl:
                        widget.player.coverArtUrl(album.coverArtId, size: 420),
                    palette: album.palette,
                    size: 152,
                    borderRadius: 14,
                    label: album.name,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    album.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    album.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLibraryTab(bool isDesktop) {
    final segments = ['Albums', 'Artists', 'Playlists', 'Favorites'];
    return ListView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 16,
        isDesktop ? 28 : 54,
        isDesktop ? 28 : 16,
        isDesktop ? 28 : 104,
      ),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            const Text(
              'Library',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            if (widget.player.isLocalMode)
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: _pickLocalFiles,
                    icon: const Icon(Icons.audio_file_rounded, size: 18),
                    label: const Text('Add Files'),
                  ),
                  if (isDesktop)
                    TextButton.icon(
                      onPressed: _pickLocalFolder,
                      icon: const Icon(Icons.create_new_folder_rounded,
                          size: 18),
                      label: const Text('Add Folder'),
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(segments.length, (i) {
            return ChoiceChip(
              label: Text(segments[i]),
              selected: _libraryTab == i,
              onSelected: (_) => setState(() => _libraryTab = i),
              selectedColor: const Color(0xFFFA2D48).withValues(alpha: 0.28),
            );
          }),
        ),
        const SizedBox(height: 20),
        if (_libraryTab == 0)
          _newestAlbums.isEmpty
              ? _buildLocalEmptyState(isDesktop)
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isDesktop ? 200 : 185,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: _newestAlbums.length,
                  itemBuilder: (context, idx) {
                    final album = _newestAlbums[idx];
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _openAlbum(album),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) => ArtworkTile(
                                imageUrl: widget.player.coverArtUrl(
                                  album.coverArtId,
                                  size: 420,
                                ),
                                palette: album.palette,
                                size: constraints.maxWidth,
                                borderRadius: 14,
                                label: album.name,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            album.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            album.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                )
        else if (_libraryTab == 1)
          ..._artists.map(
            (a) => ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    const Color(0xFFFA2D48).withValues(alpha: 0.2),
                child: const Icon(Icons.person_rounded, color: Colors.white),
              ),
              title: Text(a.name),
              subtitle: Text('${a.albumCount} albums'),
            ),
          )
        else if (_libraryTab == 2)
          _playlists.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      widget.player.isLocalMode
                          ? 'Group local songs into folders to browse them as albums.'
                          : 'No playlists found.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                )
              : Column(
                  children: _playlists
                      .map(
                        (p) => ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.queue_music_rounded),
                          ),
                          title: Text(p.name),
                          subtitle: Text(
                            '${p.songCount} songs${p.comment != null ? ' · ${p.comment}' : ''}',
                          ),
                          onTap: () async {
                            if (widget.player.isDemoMode) {
                              await widget.player
                                  .playQueue(DemoCatalog.allTracks);
                            } else {
                              final tracks = await widget.player.client!
                                  .getPlaylistTracks(p.id);
                              await widget.player.playQueue(tracks);
                            }
                          },
                        ),
                      )
                      .toList(),
                )
        else if (_starred.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(
                'No favorites yet. Tap the heart icon on any track.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
              ),
            ),
          )
        else
          ..._starred.map((t) => _trackRow(t, _starred)),
      ],
    );
  }

  Widget _buildSearchTab(bool isDesktop) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 16,
        isDesktop ? 28 : 54,
        isDesktop ? 28 : 16,
        isDesktop ? 28 : 104,
      ),
      children: [
        const Text(
          'Search',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchCtrl,
          onChanged: _onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Songs, albums, artists...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchCtrl.clear();
                      _onSearchChanged('');
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 20),
        if (_searching)
          const Center(child: CircularProgressIndicator())
        else if (_searchCtrl.text.trim().isEmpty)
          Text(
            widget.player.isLocalMode
                ? 'Search across your local audio files and folders.'
                : 'Search across your music library.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.58)),
          )
        else ...[
          if (_searchSongs.isNotEmpty) ...[
            _sectionTitle('Songs'),
            const SizedBox(height: 8),
            ..._searchSongs.map((t) => _trackRow(t, _searchSongs)),
            const SizedBox(height: 20),
          ],
          if (_searchAlbums.isNotEmpty) ...[
            _sectionTitle('Albums'),
            const SizedBox(height: 10),
            _albumShelf(_searchAlbums),
            const SizedBox(height: 20),
          ],
          if (_searchArtists.isNotEmpty) ...[
            _sectionTitle('Artists'),
            const SizedBox(height: 8),
            ..._searchArtists.map(
              (a) => ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
                title: Text(a.name),
                subtitle: Text('${a.albumCount} albums'),
              ),
            ),
          ],
          if (_searchSongs.isEmpty &&
              _searchAlbums.isEmpty &&
              _searchArtists.isEmpty)
            Text(
              'No results found.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
        ],
      ],
    );
  }

  Widget _buildSettingsTab() {
    final s = widget.player.settings;
    final isDesktop = MediaQuery.of(context).size.width >= 820;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 16,
        isDesktop ? 28 : 54,
        isDesktop ? 28 : 16,
        104,
      ),
      children: [
        const Text(
          'Settings',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 18),
        _sectionTitle('Source'),
        Card(
          color: const Color(0xFF14141C),
          child: ListTile(
            leading: Icon(
              widget.player.isLocalMode
                  ? Icons.folder_rounded
                  : widget.player.isDemoMode
                      ? Icons.auto_awesome_rounded
                      : Icons.dns_rounded,
              color: const Color(0xFFFA2D48),
            ),
            title: Text(
              widget.player.isLocalMode
                  ? 'Local Music (${widget.player.localTracks.length} tracks)'
                  : widget.player.isDemoMode
                      ? 'Demo Library'
                      : (widget.player.serverConfig?.normalizedUrl ??
                          'Not connected'),
            ),
            subtitle: Text(
              widget.player.isLocalMode
                  ? 'Playing audio files directly from your device'
                  : widget.player.isDemoMode
                      ? 'Tap to switch to Local Music or a server'
                      : 'Signed in as ${widget.player.serverConfig?.username ?? ""}',
            ),
            trailing: TextButton(
              onPressed: _openServerSetup,
              child: const Text('Switch'),
            ),
          ),
        ),
        if (widget.player.isLocalMode) ...[
          const SizedBox(height: 16),
          _sectionTitle('Local Music Folders & Files'),
          Card(
            color: const Color(0xFF14141C),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.audio_file_rounded),
                  title: const Text('Add audio files'),
                  subtitle: Text(
                    '${widget.player.localFiles.length} individually added file(s)',
                  ),
                  onTap: _pickLocalFiles,
                ),
                if (isDesktop)
                  ListTile(
                    leading: const Icon(Icons.create_new_folder_rounded),
                    title: const Text('Add music folder'),
                    subtitle: Text(
                      '${widget.player.localFolders.length} saved folder(s)',
                    ),
                    onTap: _pickLocalFolder,
                  ),
                ...widget.player.localFolders.map(
                  (folder) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.folder_outlined, size: 18),
                    title: Text(
                      folder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove folder',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () async {
                        await widget.player.removeLocalFolder(folder);
                        await _refreshLibrary();
                      },
                    ),
                  ),
                ),
                if (widget.player.localFolders.isNotEmpty ||
                    widget.player.localFiles.isNotEmpty)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_sweep_rounded,
                      color: Color(0xFFFF8A8A),
                    ),
                    title: const Text(
                      'Clear local library list',
                      style: TextStyle(color: Color(0xFFFF8A8A)),
                    ),
                    subtitle: const Text(
                      'Only removes entries from ANTI MUSIC (keeps your files safe)',
                    ),
                    onTap: () async {
                      await widget.player.clearLocalLibrary();
                      await _refreshLibrary();
                    },
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        _sectionTitle('Audio & Playback'),
        Card(
          color: const Color(0xFF14141C),
          child: Column(
            children: [
              if (!widget.player.isLocalMode)
                ListTile(
                  title: const Text('Streaming quality'),
                  subtitle: Text(s.quality.label),
                  trailing: DropdownButton<AudioQuality>(
                    value: s.quality,
                    underline: const SizedBox.shrink(),
                    items: AudioQuality.values
                        .map(
                          (q) => DropdownMenuItem(
                            value: q,
                            child: Text(q.label),
                          ),
                        )
                        .toList(),
                    onChanged: (q) {
                      if (q != null) {
                        widget.player.updateSettings(s.copyWith(quality: q));
                      }
                    },
                  ),
                ),
              SwitchListTile(
                title: const Text('Show lossless / format badges'),
                value: s.showLosslessBadges,
                onChanged: (v) => widget.player.updateSettings(
                  s.copyWith(showLosslessBadges: v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _sectionTitle('Lyrics & Visuals'),
        Card(
          color: const Color(0xFF14141C),
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Reduce motion'),
                subtitle: const Text('Pause animated artwork background'),
                value: s.reduceMotion,
                onChanged: (v) => widget.player.updateSettings(
                  s.copyWith(reduceMotion: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Show lyric translations'),
                value: s.showTranslation,
                onChanged: (v) => widget.player.updateSettings(
                  s.copyWith(showTranslation: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Online synced lyrics fallback (LRCLIB)'),
                value: s.enableOnlineLyrics,
                onChanged: (v) => widget.player.updateSettings(
                  s.copyWith(enableOnlineLyrics: v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _sectionTitle('About'),
        const Card(
          color: Color(0xFF14141C),
          child: ListTile(
            leading: Icon(Icons.info_outline_rounded),
            title: Text('ANTI MUSIC 1.1.0'),
            subtitle: Text(
              'Cross-platform Android & Windows edition with Local Music & official YouTube embeds.\n'
              'Inspired by Luma Music & Cassette · Licensed under MPL-2.0.',
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () async {
            await widget.player.signOut();
          },
          icon: const Icon(Icons.swap_horiz_rounded),
          label: const Text('Return to Start Screen'),
        ),
      ],
    );
  }

  void _openServerSetup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => ServerSetupScreen(
          player: widget.player,
          onConnected: () {
            Navigator.of(ctx).pop();
            unawaited(_refreshLibrary());
          },
        ),
      ),
    );
  }

  Widget _trackRow(Track track, List<Track> contextList) {
    final isCurrent = widget.player.currentTrack?.id == track.id;
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: ArtworkTile(
        imageUrl: widget.player.coverArtUrl(track.coverArtId, size: 140),
        palette: track.palette,
        size: 46,
        borderRadius: 9,
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
          color: isCurrent ? const Color(0xFFFA2D48) : Colors.white,
        ),
      ),
      subtitle: Text(
        widget.player.settings.showLosslessBadges
            ? '${track.artist} · ${track.qualityBadge}'
            : '${track.artist} · ${track.album}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: Colors.white.withValues(alpha: 0.58),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Favorite',
            onPressed: () => widget.player.toggleStar(track),
            icon: Icon(
              widget.player.isStarred(track)
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 18,
              color: widget.player.isStarred(track)
                  ? const Color(0xFFFA2D48)
                  : Colors.white.withValues(alpha: 0.45),
            ),
          ),
          if (track.durationSeconds > 0)
            Text(
              formatDuration(Duration(seconds: track.durationSeconds)),
              style: TextStyle(
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ),
        ],
      ),
      onTap: () {
        final idx = contextList.indexWhere((t) => t.id == track.id);
        widget.player.playQueue(contextList, startIndex: idx < 0 ? 0 : idx);
      },
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      );
}
