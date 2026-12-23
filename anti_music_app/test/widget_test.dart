// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:anti_music/models/models.dart';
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
}
