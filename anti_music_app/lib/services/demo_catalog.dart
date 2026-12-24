// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:material_ui/material_ui.dart';
import '../models/models.dart';

class DemoCatalog {
  static const List<Album> albums = [
    Album(
      id: 'demo-album-1',
      name: 'Midnight Glass',
      artist: 'Nova Echo',
      artistId: 'demo-artist-1',
      year: 2026,
      genre: 'Electronic',
      songCount: 3,
      durationSeconds: 618,
      palette: [Color(0xFFFA2D48), Color(0xFF7C3AED), Color(0xFF0F172A)],
      tracks: [
        Track(
          id: 'demo-track-1',
          title: 'Neon Horizon',
          artist: 'Nova Echo',
          album: 'Midnight Glass',
          albumId: 'demo-album-1',
          artistId: 'demo-artist-1',
          durationSeconds: 214,
          trackNumber: 1,
          year: 2026,
          genre: 'Electronic',
          suffix: 'flac',
          bitDepth: 24,
          samplingRate: 96000,
          isStarred: true,
          palette: [Color(0xFFFA2D48), Color(0xFF7C3AED), Color(0xFF0F172A)],
        ),
        Track(
          id: 'demo-track-2',
          title: 'Velvet Frequency',
          artist: 'Nova Echo',
          album: 'Midnight Glass',
          albumId: 'demo-album-1',
          artistId: 'demo-artist-1',
          durationSeconds: 196,
          trackNumber: 2,
          year: 2026,
          genre: 'Electronic',
          suffix: 'flac',
          bitDepth: 24,
          samplingRate: 96000,
          palette: [Color(0xFFEC4899), Color(0xFF6366F1), Color(0xFF0B1120)],
        ),
        Track(
          id: 'demo-track-3',
          title: 'Afterglow Transit',
          artist: 'Nova Echo',
          album: 'Midnight Glass',
          albumId: 'demo-album-1',
          artistId: 'demo-artist-1',
          durationSeconds: 208,
          trackNumber: 3,
          year: 2026,
          genre: 'Ambient',
          suffix: 'flac',
          bitDepth: 16,
          samplingRate: 44100,
          palette: [Color(0xFFF43F5E), Color(0xFF0EA5E9), Color(0xFF0F172A)],
        ),
      ],
    ),
    Album(
      id: 'demo-album-2',
      name: 'Coastal Static',
      artist: 'Harbor Lines',
      artistId: 'demo-artist-2',
      year: 2025,
      genre: 'Indie Pop',
      songCount: 2,
      durationSeconds: 405,
      palette: [Color(0xFF0EA5E9), Color(0xFF14B8A6), Color(0xFF082F49)],
      tracks: [
        Track(
          id: 'demo-track-4',
          title: 'Saltwater Radio',
          artist: 'Harbor Lines',
          album: 'Coastal Static',
          albumId: 'demo-album-2',
          artistId: 'demo-artist-2',
          durationSeconds: 198,
          trackNumber: 1,
          year: 2025,
          genre: 'Indie Pop',
          suffix: 'flac',
          bitDepth: 24,
          samplingRate: 48000,
          isStarred: true,
          palette: [Color(0xFF0EA5E9), Color(0xFF14B8A6), Color(0xFF082F49)],
        ),
        Track(
          id: 'demo-track-5',
          title: 'Paper Lanterns',
          artist: 'Harbor Lines',
          album: 'Coastal Static',
          albumId: 'demo-album-2',
          artistId: 'demo-artist-2',
          durationSeconds: 207,
          trackNumber: 2,
          year: 2025,
          genre: 'Indie Pop',
          suffix: 'flac',
          bitDepth: 16,
          samplingRate: 44100,
          palette: [Color(0xFF38BDF8), Color(0xFF2DD4BF), Color(0xFF0F172A)],
        ),
      ],
    ),
    Album(
      id: 'demo-album-3',
      name: 'Solaris Tape',
      artist: 'Kairo',
      artistId: 'demo-artist-3',
      year: 2026,
      genre: 'Lo-Fi',
      songCount: 2,
      durationSeconds: 362,
      palette: [Color(0xFFF59E0B), Color(0xFFEA580C), Color(0xFF1C1917)],
      tracks: [
        Track(
          id: 'demo-track-6',
          title: 'Amber Dusk',
          artist: 'Kairo',
          album: 'Solaris Tape',
          albumId: 'demo-album-3',
          artistId: 'demo-artist-3',
          durationSeconds: 174,
          trackNumber: 1,
          year: 2026,
          genre: 'Lo-Fi',
          suffix: 'alac',
          bitDepth: 24,
          samplingRate: 48000,
          palette: [Color(0xFFF59E0B), Color(0xFFEA580C), Color(0xFF1C1917)],
        ),
        Track(
          id: 'demo-track-7',
          title: 'Cassette Drift',
          artist: 'Kairo',
          album: 'Solaris Tape',
          albumId: 'demo-album-3',
          artistId: 'demo-artist-3',
          durationSeconds: 188,
          trackNumber: 2,
          year: 2026,
          genre: 'Lo-Fi',
          suffix: 'mp3',
          bitRate: 320,
          palette: [Color(0xFFFB923C), Color(0xFFDC2626), Color(0xFF18181B)],
        ),
      ],
    ),
  ];

  static const List<Artist> artists = [
    Artist(id: 'demo-artist-1', name: 'Nova Echo', albumCount: 1),
    Artist(id: 'demo-artist-2', name: 'Harbor Lines', albumCount: 1),
    Artist(id: 'demo-artist-3', name: 'Kairo', albumCount: 1),
  ];

  static const List<Playlist> playlists = [
    Playlist(
      id: 'demo-pl-1',
      name: 'Late Night Drive',
      comment: 'Glowing synths & lossless vibes',
      songCount: 4,
      durationSeconds: 792,
    ),
    Playlist(
      id: 'demo-pl-2',
      name: 'Focus Flow',
      comment: 'Warm ambient and indie essentials',
      songCount: 3,
      durationSeconds: 593,
    ),
  ];

  static List<Track> get allTracks =>
      albums.expand((a) => a.tracks).toList(growable: false);

  static Album? findAlbum(String id) {
    for (final album in albums) {
      if (album.id == id) return album;
    }
    return null;
  }

  static List<LyricLine> lyricsFor(Track track) {
    final raw = <({int ms, String line, String translation})>[
      (ms: 0, line: 'City lights dissolve across the glass', translation: 'Preview timed lyrics — connect your server for full songs'),
      (ms: 4500, line: 'Every echo holds a steady pulse', translation: 'Tap any line to jump right to that moment'),
      (ms: 9500, line: 'Turn the volume up until the room expands', translation: 'Artwork colors move softly with your music'),
      (ms: 15000, line: 'Waves of quiet static fade to gold', translation: 'Supports Navidrome, OpenSubsonic & LRCLIB lyrics'),
      (ms: 21000, line: 'Keep the needle running through the night', translation: 'Built for both Android and Windows'),
      (ms: 27000, line: 'All our memories glow in stereo', translation: 'Word-by-word highlight tracks the active line'),
      (ms: 33000, line: 'Floating past the skyline in slow motion', translation: 'Lossless & Hi-Res badges shown automatically'),
      (ms: 40000, line: 'No more noise, just rhythm and the dark', translation: 'Toggle Reduce Motion anytime in Settings'),
    ];

    return raw.map((entry) {
      final start = Duration(milliseconds: entry.ms);
      final tokens = entry.line.split(' ');
      final wordStep = (4000 / tokens.length).round();
      final words = <LyricWord>[];
      for (var i = 0; i < tokens.length; i++) {
        words.add(LyricWord(
          text: tokens[i],
          start: Duration(milliseconds: entry.ms + i * wordStep),
          end: Duration(milliseconds: entry.ms + (i + 1) * wordStep),
        ));
      }
      return LyricLine(
        timestamp: start,
        text: entry.line,
        translation: entry.translation,
        words: words,
      );
    }).toList(growable: false);
  }
}
