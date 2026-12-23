// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

class SubsonicClient {
  final ServerConfig config;
  final http.Client _http = http.Client();
  static const _apiVersion = '1.16.1';
  static const _clientName = 'ANTI-MUSIC';

  SubsonicClient(this.config);

  static const _palettes = <List<Color>>[
    [Color(0xFFFA2D48), Color(0xFF7C3AED), Color(0xFF0F172A)],
    [Color(0xFF0EA5E9), Color(0xFF14B8A6), Color(0xFF082F49)],
    [Color(0xFFF59E0B), Color(0xFFEA580C), Color(0xFF1C1917)],
    [Color(0xFFEC4899), Color(0xFF6366F1), Color(0xFF0B1120)],
    [Color(0xFF22C55E), Color(0xFF0D9488), Color(0xFF052E16)],
    [Color(0xFFA855F7), Color(0xFF3B82F6), Color(0xFF0F172A)],
  ];

  List<Color> _paletteFor(String seed) {
    final hash = seed.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
    return _palettes[hash % _palettes.length];
  }

  Map<String, String> _authParams([Map<String, String>? extra]) {
    final rand = Random.secure();
    final saltBytes = List<int>.generate(12, (_) => rand.nextInt(256));
    final salt = saltBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final token = md5.convert(utf8.encode('${config.password}$salt')).toString();
    return {
      'u': config.username,
      't': token,
      's': salt,
      'v': _apiVersion,
      'c': _clientName,
      'f': 'json',
      ...?extra,
    };
  }

  Uri _buildUri(String endpoint, [Map<String, String>? params]) {
    final base = config.normalizedUrl;
    return Uri.parse('$base/rest/$endpoint').replace(
      queryParameters: _authParams(params),
    );
  }

  Future<Map<String, dynamic>> _get(
    String endpoint, [
    Map<String, String>? params,
  ]) async {
    final uri = _buildUri(endpoint, params);
    final res = await _http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode} from server');
    }
    final decoded = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final root = decoded['subsonic-response'] as Map<String, dynamic>?;
    if (root == null) {
      throw Exception('Invalid Subsonic/OpenSubsonic response');
    }
    if (root['status'] != 'ok') {
      final err = root['error'] as Map<String, dynamic>?;
      throw Exception(err?['message'] ?? 'Authentication or server error');
    }
    return root;
  }

  String? coverArtUrl(String? coverArtId, {int size = 600}) {
    if (coverArtId == null || coverArtId.isEmpty || config.useDemoMode) {
      return null;
    }
    return _buildUri('getCoverArt', {
      'id': coverArtId,
      'size': '$size',
    }).toString();
  }

  String streamUrl(String trackId, {int? maxBitRate}) {
    final params = <String, String>{'id': trackId};
    if (maxBitRate != null && maxBitRate > 0) {
      params['maxBitRate'] = '$maxBitRate';
    }
    return _buildUri('stream', params).toString();
  }

  Future<String> ping() async {
    final res = await _get('ping');
    final serverVersion = res['serverVersion'] as String?;
    final type = res['type'] as String? ?? 'OpenSubsonic';
    return serverVersion != null ? '$type $serverVersion' : type;
  }

  Future<List<Album>> getAlbumList({
    String type = 'newest',
    int size = 20,
    int offset = 0,
  }) async {
    final res = await _get('getAlbumList2', {
      'type': type,
      'size': '$size',
      'offset': '$offset',
    });
    final list = (res['albumList2']?['album'] as List<dynamic>?) ?? const [];
    return list.map((e) => _parseAlbum(e as Map<String, dynamic>)).toList();
  }

  Future<Album> getAlbum(String id) async {
    final res = await _get('getAlbum', {'id': id});
    final raw = res['album'] as Map<String, dynamic>;
    final songs = (raw['song'] as List<dynamic>?) ?? const [];
    final palette = _paletteFor(raw['id']?.toString() ?? id);
    final tracks = songs
        .map((s) => _parseTrack(s as Map<String, dynamic>, palette: palette))
        .toList();
    return Album(
      id: raw['id']?.toString() ?? id,
      name: (raw['name'] ?? raw['title'] ?? 'Unknown Album').toString(),
      artist: (raw['artist'] ?? 'Unknown Artist').toString(),
      artistId: raw['artistId']?.toString(),
      year: (raw['year'] as num?)?.toInt(),
      genre: raw['genre']?.toString(),
      songCount: (raw['songCount'] as num?)?.toInt() ?? tracks.length,
      durationSeconds: (raw['duration'] as num?)?.toInt() ?? 0,
      coverArtId: raw['coverArt']?.toString(),
      tracks: tracks,
      palette: palette,
    );
  }

  Future<List<Track>> getRandomSongs({int size = 20}) async {
    final res = await _get('getRandomSongs', {'size': '$size'});
    final list = (res['randomSongs']?['song'] as List<dynamic>?) ?? const [];
    return list.map((e) => _parseTrack(e as Map<String, dynamic>)).toList();
  }

  Future<List<Track>> getStarredSongs() async {
    final res = await _get('getStarred2');
    final list = (res['starred2']?['song'] as List<dynamic>?) ?? const [];
    return list.map((e) => _parseTrack(e as Map<String, dynamic>)).toList();
  }

  Future<List<Artist>> getArtists() async {
    final res = await _get('getArtists');
    final indexes = (res['artists']?['index'] as List<dynamic>?) ?? const [];
    final artists = <Artist>[];
    for (final idx in indexes) {
      final list = (idx['artist'] as List<dynamic>?) ?? const [];
      for (final a in list) {
        final m = a as Map<String, dynamic>;
        artists.add(Artist(
          id: m['id'].toString(),
          name: (m['name'] ?? 'Unknown Artist').toString(),
          albumCount: (m['albumCount'] as num?)?.toInt() ?? 0,
          coverArtId: m['coverArt']?.toString(),
        ));
      }
    }
    return artists;
  }

  Future<List<Playlist>> getPlaylists() async {
    final res = await _get('getPlaylists');
    final list = (res['playlists']?['playlist'] as List<dynamic>?) ?? const [];
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      return Playlist(
        id: m['id'].toString(),
        name: (m['name'] ?? 'Playlist').toString(),
        comment: m['comment']?.toString(),
        songCount: (m['songCount'] as num?)?.toInt() ?? 0,
        durationSeconds: (m['duration'] as num?)?.toInt() ?? 0,
        coverArtId: m['coverArt']?.toString(),
      );
    }).toList();
  }

  Future<List<Track>> getPlaylistTracks(String playlistId) async {
    final res = await _get('getPlaylist', {'id': playlistId});
    final list = (res['playlist']?['entry'] as List<dynamic>?) ?? const [];
    return list.map((e) => _parseTrack(e as Map<String, dynamic>)).toList();
  }

  Future<({List<Track> songs, List<Album> albums, List<Artist> artists})> search(
    String query,
  ) async {
    final res = await _get('search3', {
      'query': query,
      'songCount': '25',
      'albumCount': '12',
      'artistCount': '8',
    });
    final s = res['searchResult3'] as Map<String, dynamic>? ?? const {};
    final songs = ((s['song'] as List<dynamic>?) ?? const [])
        .map((e) => _parseTrack(e as Map<String, dynamic>))
        .toList();
    final albums = ((s['album'] as List<dynamic>?) ?? const [])
        .map((e) => _parseAlbum(e as Map<String, dynamic>))
        .toList();
    final artists = ((s['artist'] as List<dynamic>?) ?? const []).map((e) {
      final m = e as Map<String, dynamic>;
      return Artist(
        id: m['id'].toString(),
        name: (m['name'] ?? 'Unknown Artist').toString(),
        albumCount: (m['albumCount'] as num?)?.toInt() ?? 0,
        coverArtId: m['coverArt']?.toString(),
      );
    }).toList();
    return (songs: songs, albums: albums, artists: artists);
  }

  Future<void> setStarred(String trackId, bool starred) async {
    await _get(starred ? 'star' : 'unstar', {'id': trackId});
  }

  Future<List<LyricLine>> fetchLyrics(
    Track track, {
    bool allowOnlineFallback = true,
  }) async {
    // 1. OpenSubsonic structured lyrics
    try {
      final res = await _get('getLyricsBySongId', {'id': track.id});
      final list =
          (res['lyricsList']?['structuredLyrics'] as List<dynamic>?) ?? const [];
      if (list.isNotEmpty) {
        final chosen = list.firstWhere(
          (l) => l['synced'] == true,
          orElse: () => list.first,
        ) as Map<String, dynamic>;
        final lines = (chosen['line'] as List<dynamic>?) ?? const [];
        if (lines.isNotEmpty) {
          return lines.map((line) {
            final m = line as Map<String, dynamic>;
            final startMs = (m['start'] as num?)?.toInt() ?? 0;
            final value = (m['value'] ?? '').toString();
            return LyricLine(
              timestamp: Duration(milliseconds: startMs),
              text: value,
            );
          }).toList();
        }
      }
    } catch (_) {
      // Fallback below
    }

    // 2. Classic Subsonic lyrics
    try {
      final res = await _get('getLyrics', {
        'artist': track.artist,
        'title': track.title,
      });
      final value = res['lyrics']?['value']?.toString();
      if (value != null && value.trim().isNotEmpty) {
        final parsed = parseLrc(value);
        if (parsed.isNotEmpty) return parsed;
      }
    } catch (_) {
      // Fallback below
    }

    // 3. Optional LRCLIB synced lyrics lookup
    if (allowOnlineFallback) {
      return fetchOnlineLyrics(track);
    }

    return const [];
  }

  static Future<List<LyricLine>> fetchOnlineLyrics(Track track) async {
    try {
      final uri = Uri.parse('https://lrclib.net/api/get').replace(
        queryParameters: {
          'track_name': track.title,
          'artist_name': track.artist,
          'album_name': track.album,
          if (track.durationSeconds > 0) 'duration': '${track.durationSeconds}',
        },
      );
      final res = await http.get(uri, headers: {
        'User-Agent': 'ANTI-MUSIC/1.0 (cross-platform music client)',
      }).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final json =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final synced = json['syncedLyrics'] as String?;
        if (synced != null && synced.trim().isNotEmpty) {
          return parseLrc(synced);
        }
        final plain = json['plainLyrics'] as String?;
        if (plain != null && plain.trim().isNotEmpty) {
          return parseLrc(plain);
        }
      }
    } catch (_) {
      // Ignore network errors for optional lyrics
    }
    return const [];
  }

  static List<LyricLine> parseLrc(String raw) {
    final regex = RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]\s*(.*)');
    final synced = <LyricLine>[];
    final plain = <LyricLine>[];

    for (final line in raw.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final match = regex.firstMatch(trimmed);
      if (match != null) {
        final min = int.parse(match.group(1)!);
        final sec = int.parse(match.group(2)!);
        final fracRaw = match.group(3) ?? '0';
        final ms = fracRaw.length == 3
            ? int.parse(fracRaw)
            : fracRaw.length == 2
                ? int.parse(fracRaw) * 10
                : int.parse(fracRaw) * 100;
        final text = match.group(4)?.trim() ?? '';
        if (text.isNotEmpty) {
          synced.add(LyricLine(
            timestamp: Duration(minutes: min, seconds: sec, milliseconds: ms),
            text: text,
          ));
        }
      } else if (!trimmed.startsWith('[')) {
        plain.add(LyricLine(timestamp: Duration.zero, text: trimmed));
      }
    }

    if (synced.isNotEmpty) {
      synced.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return synced;
    }
    return plain;
  }

  Album _parseAlbum(Map<String, dynamic> m) {
    final id = m['id'].toString();
    return Album(
      id: id,
      name: (m['name'] ?? m['title'] ?? 'Unknown Album').toString(),
      artist: (m['artist'] ?? 'Unknown Artist').toString(),
      artistId: m['artistId']?.toString(),
      year: (m['year'] as num?)?.toInt(),
      genre: m['genre']?.toString(),
      songCount: (m['songCount'] as num?)?.toInt() ?? 0,
      durationSeconds: (m['duration'] as num?)?.toInt() ?? 0,
      coverArtId: m['coverArt']?.toString(),
      palette: _paletteFor(id),
    );
  }

  Track _parseTrack(Map<String, dynamic> m, {List<Color>? palette}) {
    final albumId = (m['albumId'] ?? m['id']).toString();
    return Track(
      id: m['id'].toString(),
      title: (m['title'] ?? 'Untitled').toString(),
      artist: (m['artist'] ?? 'Unknown Artist').toString(),
      album: (m['album'] ?? 'Unknown Album').toString(),
      albumId: albumId,
      artistId: m['artistId']?.toString(),
      durationSeconds: (m['duration'] as num?)?.toInt() ?? 0,
      trackNumber: (m['track'] as num?)?.toInt(),
      year: (m['year'] as num?)?.toInt(),
      genre: m['genre']?.toString(),
      suffix: m['suffix']?.toString(),
      bitRate: (m['bitRate'] as num?)?.toInt(),
      bitDepth: (m['bitDepth'] as num?)?.toInt(),
      samplingRate: (m['samplingRate'] as num?)?.toInt(),
      coverArtId: m['coverArt']?.toString(),
      isStarred: m['starred'] != null,
      palette: palette ?? _paletteFor(albumId),
    );
  }

  void dispose() {
    _http.close();
  }
}
