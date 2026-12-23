// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../models/models.dart';
import 'subsonic_client.dart';

class LocalLibraryService {
  static const supportedExtensions = <String>{
    'mp3',
    'flac',
    'm4a',
    'wav',
    'aac',
    'ogg',
    'opus',
    'wma',
    'alac',
    'aiff',
  };

  static const _palettes = <List<Color>>[
    [Color(0xFFFA2D48), Color(0xFF7C3AED), Color(0xFF0F172A)],
    [Color(0xFF0EA5E9), Color(0xFF14B8A6), Color(0xFF082F49)],
    [Color(0xFFF59E0B), Color(0xFFEA580C), Color(0xFF1C1917)],
    [Color(0xFFEC4899), Color(0xFF6366F1), Color(0xFF0B1120)],
    [Color(0xFF22C55E), Color(0xFF0D9488), Color(0xFF052E16)],
    [Color(0xFFA855F7), Color(0xFF3B82F6), Color(0xFF0F172A)],
  ];

  static List<Color> paletteFor(String seed) {
    final hash =
        seed.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
    return _palettes[hash % _palettes.length];
  }

  static bool isSupportedAudioFile(String filePath) {
    final ext = p.extension(filePath).toLowerCase().replaceFirst('.', '');
    return supportedExtensions.contains(ext);
  }

  /// Parses clean metadata (track number, artist, title, album) from a local audio path.
  static Track parseTrackFromPath(
    String filePath, {
    Set<String> starredIds = const {},
  }) {
    final baseName = p.basenameWithoutExtension(filePath).trim();
    final ext = p.extension(filePath).toLowerCase().replaceFirst('.', '');
    final parentName = p.basename(p.dirname(filePath)).trim();
    final album = (parentName.isEmpty ||
            parentName == '.' ||
            parentName == p.separator)
        ? 'Local Music'
        : parentName;

    var cleaned = baseName.replaceAll('_', ' ').trim();
    int? trackNum;

    // Leading track number e.g. "01 - Title", "01. Title", "1 Title"
    final leadNum = RegExp(r'^(\d{1,3})\s*[-._)]\s*(.+)$').firstMatch(cleaned);
    if (leadNum != null) {
      trackNum = int.tryParse(leadNum.group(1)!);
      cleaned = leadNum.group(2)!.trim();
    }

    var artist = 'Local Artist';
    var title = cleaned;

    // "Artist - Title"
    final dashIdx = cleaned.indexOf(' - ');
    if (dashIdx > 0 && dashIdx + 3 < cleaned.length) {
      artist = cleaned.substring(0, dashIdx).trim();
      title = cleaned.substring(dashIdx + 3).trim();
    }

    final id = 'local:${filePath.hashCode.toRadixString(16)}';
    final albumId = 'local-album:${album.toLowerCase()}';
    final artistId = 'local-artist:${artist.toLowerCase()}';

    return Track(
      id: id,
      title: title.isEmpty ? baseName : title,
      artist: artist.isEmpty ? 'Local Artist' : artist,
      album: album,
      albumId: albumId,
      artistId: artistId,
      durationSeconds: 0,
      trackNumber: trackNum,
      suffix: ext.isEmpty ? 'audio' : ext,
      localPath: filePath,
      isStarred: starredIds.contains(id),
      palette: paletteFor(album),
    );
  }

  /// Recursively scans a folder for supported local audio files.
  static Future<List<String>> scanFolder(String dirPath) async {
    final results = <String>[];
    final dir = Directory(dirPath);
    if (!await dir.exists()) return results;

    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File && isSupportedAudioFile(entity.path)) {
          results.add(entity.path);
        }
      }
    } catch (_) {
      // Ignore unreadable subdirectories
    }
    results.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return results;
  }

  /// Builds the deduplicated list of local tracks from saved folders and picked files.
  static Future<List<Track>> loadTracks({
    required List<String> folders,
    required List<String> files,
    Set<String> starredIds = const {},
  }) async {
    final seenPaths = <String>{};
    final tracks = <Track>[];

    for (final filePath in files) {
      if (seenPaths.contains(filePath)) continue;
      if (File(filePath).existsSync() && isSupportedAudioFile(filePath)) {
        seenPaths.add(filePath);
        tracks.add(parseTrackFromPath(filePath, starredIds: starredIds));
      }
    }

    for (final folder in folders) {
      final scanned = await scanFolder(folder);
      for (final filePath in scanned) {
        if (seenPaths.contains(filePath)) continue;
        seenPaths.add(filePath);
        tracks.add(parseTrackFromPath(filePath, starredIds: starredIds));
      }
    }

    tracks.sort((a, b) {
      final albumCmp = a.album.toLowerCase().compareTo(b.album.toLowerCase());
      if (albumCmp != 0) return albumCmp;
      final ta = a.trackNumber ?? 9999;
      final tb = b.trackNumber ?? 9999;
      if (ta != tb) return ta.compareTo(tb);
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return tracks;
  }

  static List<Album> groupAlbums(List<Track> tracks) {
    final map = <String, List<Track>>{};
    for (final t in tracks) {
      map.putIfAbsent(t.albumId, () => []).add(t);
    }
    return map.entries.map((e) {
      final first = e.value.first;
      return Album(
        id: e.key,
        name: first.album,
        artist: first.artist,
        artistId: first.artistId,
        songCount: e.value.length,
        durationSeconds:
            e.value.fold<int>(0, (sum, t) => sum + t.durationSeconds),
        tracks: e.value,
        palette: first.palette,
      );
    }).toList();
  }

  static List<Artist> groupArtists(List<Track> tracks) {
    final albumsByArtist = <String, Set<String>>{};
    final nameById = <String, String>{};
    for (final t in tracks) {
      final aid = t.artistId ?? 'local-artist:${t.artist.toLowerCase()}';
      nameById[aid] = t.artist;
      albumsByArtist.putIfAbsent(aid, () => <String>{}).add(t.albumId);
    }
    return albumsByArtist.entries
        .map((e) => Artist(
              id: e.key,
              name: nameById[e.key] ?? 'Local Artist',
              albumCount: e.value.length,
            ))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Reads an optional sibling `.lrc` lyric file placed next to the audio file.
  static Future<List<LyricLine>> readSidecarLyrics(String audioPath) async {
    final dir = p.dirname(audioPath);
    final base = p.basenameWithoutExtension(audioPath);
    final lrcFile = File(p.join(dir, '$base.lrc'));
    try {
      if (await lrcFile.exists()) {
        final raw = await lrcFile.readAsString();
        return SubsonicClient.parseLrc(raw);
      }
    } catch (_) {
      // Ignore unreadable sidecar lyrics
    }
    return const [];
  }
}
