// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:anti_music/models/models.dart';
import 'package:anti_music/services/local_library_service.dart';
import 'package:anti_music/services/subsonic_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseLrc parses synced timestamps in order', () {
    const sample = '''
[00:12.50]Second line
[00:02.00]First line
[00:25.125]Third line
''';
    final lines = SubsonicClient.parseLrc(sample);
    expect(lines.length, 3);
    expect(lines[0].text, 'First line');
    expect(lines[0].timestamp, const Duration(seconds: 2));
    expect(lines[1].text, 'Second line');
    expect(lines[1].timestamp, const Duration(seconds: 12, milliseconds: 500));
    expect(lines[2].text, 'Third line');
    expect(lines[2].timestamp, const Duration(seconds: 25, milliseconds: 125));
  });

  test('Track qualityBadge formats lossless Hi-Res metadata', () {
    const track = Track(
      id: '1',
      title: 'Test',
      artist: 'Artist',
      album: 'Album',
      albumId: 'a1',
      durationSeconds: 180,
      suffix: 'flac',
      bitDepth: 24,
      samplingRate: 96000,
    );
    expect(track.isLossless, isTrue);
    expect(track.qualityBadge, 'FLAC 24-bit/96kHz');
  });

  test('ServerConfig normalizes trailing slashes and missing scheme', () {
    const cfg = ServerConfig(
      url: 'music.example.com///',
      username: 'alice',
      password: 'secret',
    );
    expect(cfg.normalizedUrl, 'https://music.example.com');
    expect(cfg.isConfigured, isTrue);
  });

  test('LocalLibraryService parses track number, artist, title, and album', () {
    final track = LocalLibraryService.parseTrackFromPath(
      '/music/Midnight Glass/01 - Nova Echo - Neon Horizon.flac',
    );
    expect(track.isLocal, isTrue);
    expect(track.trackNumber, 1);
    expect(track.artist, 'Nova Echo');
    expect(track.title, 'Neon Horizon');
    expect(track.album, 'Midnight Glass');
    expect(track.suffix, 'flac');
    expect(track.qualityBadge, 'FLAC Local');
  });

  test('YouTubeEntry.extractVideoId supports watch, music, youtu.be, shorts, and raw IDs', () {
    expect(
      YouTubeEntry.extractVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(
      YouTubeEntry.extractVideoId('https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=RD'),
      'dQw4w9WgXcQ',
    );
    expect(
      YouTubeEntry.extractVideoId('https://youtu.be/dQw4w9WgXcQ?t=12'),
      'dQw4w9WgXcQ',
    );
    expect(
      YouTubeEntry.extractVideoId('https://www.youtube.com/shorts/dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(YouTubeEntry.extractVideoId('dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(YouTubeEntry.extractVideoId('https://example.com/nope'), isNull);
  });
}
