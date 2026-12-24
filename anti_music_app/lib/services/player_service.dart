// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import 'demo_catalog.dart';
import 'local_library_service.dart';
import 'storage_service.dart';
import 'subsonic_client.dart';

class PlayerService extends ChangeNotifier {
  final StorageService storage;
  final AudioPlayer _audioPlayer = AudioPlayer();

  ServerConfig? _serverConfig;
  SubsonicClient? _client;
  AppSettings _settings;

  List<String> _localFolders = [];
  List<String> _localFiles = [];
  List<Track> _localTracks = [];

  List<Track> _queue = [];
  int _currentIndex = -1;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _shuffle = false;
  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.all;
  double _volume = 0.85;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _errorMessage;

  List<LyricLine> _lyrics = [];
  bool _loadingLyrics = false;

  final Set<String> _starredIds = {};
  Timer? _demoTimer;
  final List<StreamSubscription<dynamic>> _subs = [];

  PlayerService({
    required this.storage,
    ServerConfig? initialServer,
    AppSettings? initialSettings,
  })  : _serverConfig = initialServer,
        _settings = initialSettings ?? const AppSettings() {
    _localFolders = List.of(storage.loadLocalFolders());
    _localFiles = List.of(storage.loadLocalFiles());
    _starredIds.addAll(storage.loadLocalStarred());

    if (initialServer != null &&
        !initialServer.useDemoMode &&
        !initialServer.useLocalMode) {
      _client = SubsonicClient(initialServer);
    }
    _bindAudioStreams();
    unawaited(_audioPlayer.setVolume(_volume));

    if (initialServer?.useDemoMode ?? false) {
      _seedDemoQueue();
    } else if (initialServer?.useLocalMode ?? false) {
      unawaited(reloadLocalLibrary());
    }
  }

  void _seedDemoQueue() {
    final tracks = DemoCatalog.allTracks;
    _queue = List.of(tracks);
    _currentIndex = 0;
    _duration = Duration(seconds: tracks.first.durationSeconds);
    _lyrics = DemoCatalog.lyricsFor(tracks.first);
    for (final t in tracks) {
      if (t.isStarred) _starredIds.add(t.id);
    }
  }

  void _bindAudioStreams() {
    _subs.add(_audioPlayer.onPlayerStateChanged.listen((state) {
      if (isDemoMode) return;
      _isPlaying = state == PlayerState.playing;
      if (state == PlayerState.playing || state == PlayerState.paused) {
        _isBuffering = false;
      }
      notifyListeners();
    }));

    _subs.add(_audioPlayer.onPositionChanged.listen((pos) {
      if (isDemoMode) return;
      _position = pos;
      notifyListeners();
    }));

    _subs.add(_audioPlayer.onDurationChanged.listen((dur) {
      if (isDemoMode) return;
      if (dur > Duration.zero) {
        _duration = dur;
        // Backfill local track duration once decoded by the audio engine
        final cur = currentTrack;
        if (cur != null && cur.isLocal && cur.durationSeconds == 0) {
          final updated = cur.copyWith(durationSeconds: dur.inSeconds);
          _queue[_currentIndex] = updated;
          final idx = _localTracks.indexWhere((t) => t.id == cur.id);
          if (idx >= 0) _localTracks[idx] = updated;
        }
        notifyListeners();
      }
    }));

    _subs.add(_audioPlayer.onPlayerComplete.listen((_) {
      unawaited(_handleTrackComplete());
    }));
  }

  // Getters
  ServerConfig? get serverConfig => _serverConfig;
  SubsonicClient? get client => _client;
  AppSettings get settings => _settings;
  bool get isDemoMode => _serverConfig?.useDemoMode ?? false;
  bool get isLocalMode => _serverConfig?.useLocalMode ?? false;
  bool get hasServer => _serverConfig?.isConfigured ?? false;

  List<String> get localFolders => List.unmodifiable(_localFolders);
  List<String> get localFiles => List.unmodifiable(_localFiles);
  List<Track> get localTracks => List.unmodifiable(_localTracks);

  List<Track> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  Track? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get shuffle => _shuffle;
  PlaybackRepeatMode get repeatMode => _repeatMode;
  double get volume => _volume;
  Duration get position => _position;
  Duration get duration => _duration;
  String? get errorMessage => _errorMessage;
  List<LyricLine> get lyrics => List.unmodifiable(_lyrics);
  bool get loadingLyrics => _loadingLyrics;

  bool isStarred(Track track) =>
      _starredIds.contains(track.id) || track.isStarred;

  String? coverArtUrl(String? coverArtId, {int size = 600}) =>
      _client?.coverArtUrl(coverArtId, size: size);

  Future<void> setServer(ServerConfig config) async {
    _stopDemoTimer();
    await _audioPlayer.stop();
    _client?.dispose();
    _serverConfig = config;
    _client = (config.useDemoMode || config.useLocalMode)
        ? null
        : SubsonicClient(config);
    await storage.saveServerConfig(config);
    _errorMessage = null;
    _position = Duration.zero;
    _isPlaying = false;
    _queue = [];
    _currentIndex = -1;
    _duration = Duration.zero;
    _lyrics = [];

    if (config.useDemoMode) {
      _seedDemoQueue();
    } else if (config.useLocalMode) {
      await reloadLocalLibrary();
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    _stopDemoTimer();
    await _audioPlayer.stop();
    _client?.dispose();
    _client = null;
    _serverConfig = null;
    _queue = [];
    _currentIndex = -1;
    _isPlaying = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _lyrics = [];
    await storage.clearServerConfig();
    notifyListeners();
  }

  // Local Music management
  Future<void> reloadLocalLibrary() async {
    _localTracks = await LocalLibraryService.loadTracks(
      folders: _localFolders,
      files: _localFiles,
      starredIds: _starredIds,
    );
    notifyListeners();
  }

  Future<int> addLocalFiles(List<String> paths) async {
    var added = 0;
    for (final path in paths) {
      if (path.isNotEmpty &&
          LocalLibraryService.isSupportedAudioFile(path) &&
          !_localFiles.contains(path)) {
        _localFiles.add(path);
        added += 1;
      }
    }
    await storage.saveLocalFiles(_localFiles);
    await reloadLocalLibrary();
    return added;
  }

  Future<void> addLocalFolder(String folderPath) async {
    if (folderPath.isEmpty || _localFolders.contains(folderPath)) return;
    _localFolders.add(folderPath);
    await storage.saveLocalFolders(_localFolders);
    await reloadLocalLibrary();
  }

  Future<void> removeLocalFolder(String folderPath) async {
    _localFolders.remove(folderPath);
    await storage.saveLocalFolders(_localFolders);
    await reloadLocalLibrary();
  }

  Future<void> clearLocalLibrary() async {
    _localFolders.clear();
    _localFiles.clear();
    _localTracks = [];
    if (currentTrack?.isLocal ?? false) {
      await _audioPlayer.stop();
      _queue = [];
      _currentIndex = -1;
      _isPlaying = false;
      _position = Duration.zero;
      _duration = Duration.zero;
      _lyrics = [];
    }
    await storage.saveLocalFolders(_localFolders);
    await storage.saveLocalFiles(_localFiles);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await storage.saveSettings(updated);
    notifyListeners();
  }

  Future<void> pauseForExternalPlayback() async {
    if (!_isPlaying) return;
    await togglePlayPause();
  }

  Future<void> playQueue(
    List<Track> tracks, {
    int startIndex = 0,
    bool shuffleStart = false,
  }) async {
    if (tracks.isEmpty) return;
    _queue = List.of(tracks);
    if (shuffleStart) {
      _shuffle = true;
      _queue.shuffle(Random());
      _currentIndex = 0;
    } else {
      _currentIndex = startIndex.clamp(0, _queue.length - 1);
    }
    await _startCurrentTrack();
  }

  Future<void> playTrack(Track track) async {
    final existing = _queue.indexWhere((t) => t.id == track.id);
    if (existing >= 0) {
      _currentIndex = existing;
    } else {
      _queue.insert(_currentIndex + 1, track);
      _currentIndex = _currentIndex + 1;
    }
    await _startCurrentTrack();
  }

  Future<void> jumpToQueueIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _currentIndex = index;
    await _startCurrentTrack();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    if (index == _currentIndex) return;
    _queue.removeAt(index);
    if (index < _currentIndex) _currentIndex -= 1;
    notifyListeners();
  }

  void clearUpcoming() {
    final track = currentTrack;
    if (track == null) {
      _queue.clear();
      _currentIndex = -1;
    } else {
      _queue = [track];
      _currentIndex = 0;
    }
    notifyListeners();
  }

  Future<void> _startCurrentTrack() async {
    final track = currentTrack;
    if (track == null) return;
    _errorMessage = null;
    _position = Duration.zero;
    _duration = Duration(
      seconds: track.durationSeconds > 0 ? track.durationSeconds : 0,
    );
    _lyrics = [];
    notifyListeners();

    unawaited(_loadLyrics(track));

    if (track.isLocal) {
      _stopDemoTimer();
      _isBuffering = true;
      notifyListeners();
      try {
        await _audioPlayer.stop();
        await _audioPlayer.play(DeviceFileSource(track.localPath!));
        _isPlaying = true;
      } catch (e) {
        _errorMessage = 'Could not play local file: $e';
        _isPlaying = false;
      } finally {
        _isBuffering = false;
        notifyListeners();
      }
      return;
    }

    if (isDemoMode) {
      _isBuffering = false;
      _duration = Duration(
        seconds: track.durationSeconds > 0 ? track.durationSeconds : 180,
      );
      _isPlaying = true;
      _startDemoTimer();
      notifyListeners();
      return;
    }

    final url = _client?.streamUrl(
      track.id,
      maxBitRate: _settings.quality.maxBitRate,
    );
    if (url == null) return;

    _isBuffering = true;
    notifyListeners();
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(url));
      _isPlaying = true;
    } catch (e) {
      _errorMessage = 'Could not play track: $e';
      _isPlaying = false;
    } finally {
      _isBuffering = false;
      notifyListeners();
    }
  }

  Future<void> _loadLyrics(Track track) async {
    _loadingLyrics = true;
    notifyListeners();

    if (track.isLocal) {
      final sidecar =
          await LocalLibraryService.readSidecarLyrics(track.localPath!);
      List<LyricLine> result = sidecar;
      if (result.isEmpty && _settings.enableOnlineLyrics) {
        result = await SubsonicClient.fetchOnlineLyrics(track);
      }
      if (currentTrack?.id == track.id) {
        _lyrics = result;
        _loadingLyrics = false;
        notifyListeners();
      }
      return;
    }

    if (isDemoMode) {
      _lyrics = DemoCatalog.lyricsFor(track);
      _loadingLyrics = false;
      notifyListeners();
      return;
    }

    final client = _client;
    if (client == null) {
      _loadingLyrics = false;
      notifyListeners();
      return;
    }
    final result = await client.fetchLyrics(
      track,
      allowOnlineFallback: _settings.enableOnlineLyrics,
    );
    if (currentTrack?.id == track.id) {
      _lyrics = result;
      _loadingLyrics = false;
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    final track = currentTrack;
    if (track == null) return;
    if (isDemoMode && !track.isLocal) {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _startDemoTimer();
      } else {
        _stopDemoTimer();
      }
      notifyListeners();
      return;
    }

    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      if (_audioPlayer.state == PlayerState.stopped) {
        await _startCurrentTrack();
      } else {
        await _audioPlayer.resume();
      }
    }
  }

  Future<void> seek(Duration target) async {
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > _duration && _duration > Duration.zero
            ? _duration
            : target);
    _position = clamped;
    notifyListeners();
    if (!(isDemoMode && !(currentTrack?.isLocal ?? false))) {
      await _audioPlayer.seek(clamped);
    }
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    await _audioPlayer.setVolume(_volume);
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cyclePlaybackRepeatMode() {
    switch (_repeatMode) {
      case PlaybackRepeatMode.off:
        _repeatMode = PlaybackRepeatMode.all;
        break;
      case PlaybackRepeatMode.all:
        _repeatMode = PlaybackRepeatMode.one;
        break;
      case PlaybackRepeatMode.one:
        _repeatMode = PlaybackRepeatMode.off;
        break;
    }
    notifyListeners();
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    if (_shuffle && _queue.length > 1) {
      final rand = Random();
      var nextIdx = _currentIndex;
      while (nextIdx == _currentIndex) {
        nextIdx = rand.nextInt(_queue.length);
      }
      _currentIndex = nextIdx;
    } else if (_currentIndex + 1 < _queue.length) {
      _currentIndex += 1;
    } else if (_repeatMode == PlaybackRepeatMode.all) {
      _currentIndex = 0;
    } else {
      _isPlaying = false;
      _stopDemoTimer();
      notifyListeners();
      return;
    }
    await _startCurrentTrack();
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    if (_currentIndex > 0) {
      _currentIndex -= 1;
    } else if (_repeatMode == PlaybackRepeatMode.all) {
      _currentIndex = _queue.length - 1;
    } else {
      await seek(Duration.zero);
      return;
    }
    await _startCurrentTrack();
  }

  Future<void> _handleTrackComplete() async {
    if (_repeatMode == PlaybackRepeatMode.one) {
      await seek(Duration.zero);
      if (isDemoMode && !(currentTrack?.isLocal ?? false)) {
        _isPlaying = true;
        _startDemoTimer();
      } else {
        await _audioPlayer.resume();
      }
      return;
    }
    await next();
  }

  Future<void> toggleStar(Track track) async {
    final currently = isStarred(track);
    if (currently) {
      _starredIds.remove(track.id);
    } else {
      _starredIds.add(track.id);
    }
    notifyListeners();

    if (track.isLocal || isLocalMode) {
      await storage.saveLocalStarred(_starredIds);
      return;
    }

    if (!isDemoMode && _client != null) {
      try {
        await _client!.setStarred(track.id, !currently);
      } catch (_) {
        if (currently) {
          _starredIds.add(track.id);
        } else {
          _starredIds.remove(track.id);
        }
        notifyListeners();
      }
    }
  }

  void _startDemoTimer() {
    _stopDemoTimer();
    _demoTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!_isPlaying || !isDemoMode) return;
      _position += const Duration(milliseconds: 200);
      if (_duration > Duration.zero && _position >= _duration) {
        unawaited(_handleTrackComplete());
      } else {
        notifyListeners();
      }
    });
  }

  void _stopDemoTimer() {
    _demoTimer?.cancel();
    _demoTimer = null;
  }

  @override
  void dispose() {
    _stopDemoTimer();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(_audioPlayer.dispose());
    _client?.dispose();
    super.dispose();
  }
}

String formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds.clamp(0, 86400);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = hours > 0 ? minutes.toString().padLeft(2, '0') : '$minutes';
  final ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}
