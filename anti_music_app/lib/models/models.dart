// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'package:material_ui/material_ui.dart';

class ServerConfig {
  final String url;
  final String username;
  final String password;
  final bool useDemoMode;

  const ServerConfig({
    required this.url,
    required this.username,
    required this.password,
    this.useDemoMode = false,
  });

  bool get isConfigured =>
      useDemoMode ||
      (url.trim().isNotEmpty &&
          username.trim().isNotEmpty &&
          password.isNotEmpty);

  String get normalizedUrl {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.isNotEmpty &&
        !trimmed.startsWith('http://') &&
        !trimmed.startsWith('https://')) {
      trimmed = 'https://$trimmed';
    }
    return trimmed;
  }

  Map<String, dynamic> toJson() => {
        'url': url,
        'username': username,
        'password': password,
        'useDemoMode': useDemoMode,
      };

  factory ServerConfig.fromJson(Map<String, dynamic> json) => ServerConfig(
        url: (json['url'] as String?) ?? '',
        username: (json['username'] as String?) ?? '',
        password: (json['password'] as String?) ?? '',
        useDemoMode: (json['useDemoMode'] as bool?) ?? false,
      );

  static const demo = ServerConfig(
    url: '',
    username: 'demo',
    password: '',
    useDemoMode: true,
  );
}

class Track {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String albumId;
  final String? artistId;
  final int durationSeconds;
  final int? trackNumber;
  final int? year;
  final String? genre;
  final String? suffix;
  final int? bitRate;
  final int? bitDepth;
  final int? samplingRate;
  final String? coverArtId;
  final bool isStarred;
  final List<Color> palette;

  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumId,
    this.artistId,
    required this.durationSeconds,
    this.trackNumber,
    this.year,
    this.genre,
    this.suffix,
    this.bitRate,
    this.bitDepth,
    this.samplingRate,
    this.coverArtId,
    this.isStarred = false,
    this.palette = const [Color(0xFFFA2D48), Color(0xFF4C1D95), Color(0xFF0F172A)],
  });

  bool get isLossless {
    final ext = (suffix ?? '').toLowerCase();
    return ext == 'flac' ||
        ext == 'alac' ||
        ext == 'wav' ||
        ext == 'aiff' ||
        ext == 'dsf';
  }

  String get qualityBadge {
    if (isLossless) {
      final ext = (suffix ?? 'FLAC').toUpperCase();
      if (bitDepth != null && samplingRate != null) {
        final khz = (samplingRate! / 1000).toStringAsFixed(
          samplingRate! % 1000 == 0 ? 0 : 1,
        );
        return '$ext $bitDepth-bit/${khz}kHz';
      }
      return '$ext Lossless';
    }
    if (bitRate != null && bitRate! > 0) {
      return '${(suffix ?? 'AAC').toUpperCase()} ${bitRate}kbps';
    }
    return (suffix ?? 'AUDIO').toUpperCase();
  }

  Track copyWith({
    bool? isStarred,
    List<Color>? palette,
  }) =>
      Track(
        id: id,
        title: title,
        artist: artist,
        album: album,
        albumId: albumId,
        artistId: artistId,
        durationSeconds: durationSeconds,
        trackNumber: trackNumber,
        year: year,
        genre: genre,
        suffix: suffix,
        bitRate: bitRate,
        bitDepth: bitDepth,
        samplingRate: samplingRate,
        coverArtId: coverArtId,
        isStarred: isStarred ?? this.isStarred,
        palette: palette ?? this.palette,
      );
}

class Album {
  final String id;
  final String name;
  final String artist;
  final String? artistId;
  final int? year;
  final String? genre;
  final int songCount;
  final int durationSeconds;
  final String? coverArtId;
  final List<Track> tracks;
  final List<Color> palette;

  const Album({
    required this.id,
    required this.name,
    required this.artist,
    this.artistId,
    this.year,
    this.genre,
    this.songCount = 0,
    this.durationSeconds = 0,
    this.coverArtId,
    this.tracks = const [],
    this.palette = const [Color(0xFFFA2D48), Color(0xFF312E81), Color(0xFF0B0B10)],
  });
}

class Artist {
  final String id;
  final String name;
  final int albumCount;
  final String? coverArtId;

  const Artist({
    required this.id,
    required this.name,
    this.albumCount = 0,
    this.coverArtId,
  });
}

class Playlist {
  final String id;
  final String name;
  final String? comment;
  final int songCount;
  final int durationSeconds;
  final String? coverArtId;

  const Playlist({
    required this.id,
    required this.name,
    this.comment,
    this.songCount = 0,
    this.durationSeconds = 0,
    this.coverArtId,
  });
}

class LyricWord {
  final String text;
  final Duration start;
  final Duration end;

  const LyricWord({
    required this.text,
    required this.start,
    required this.end,
  });
}

class LyricLine {
  final Duration timestamp;
  final String text;
  final String? translation;
  final List<LyricWord> words;

  const LyricLine({
    required this.timestamp,
    required this.text,
    this.translation,
    this.words = const [],
  });
}

enum PlaybackRepeatMode { off, all, one }

enum AudioQuality {
  lossless('Original / Lossless', null),
  high('High (320 kbps)', 320),
  balanced('Balanced (192 kbps)', 192),
  saver('Data Saver (128 kbps)', 128);

  final String label;
  final int? maxBitRate;
  const AudioQuality(this.label, this.maxBitRate);
}

class AppSettings {
  final AudioQuality quality;
  final bool reduceMotion;
  final bool showTranslation;
  final bool showLosslessBadges;
  final bool enableOnlineLyrics;
  final int crossfadeSeconds;

  const AppSettings({
    this.quality = AudioQuality.lossless,
    this.reduceMotion = false,
    this.showTranslation = true,
    this.showLosslessBadges = true,
    this.enableOnlineLyrics = true,
    this.crossfadeSeconds = 0,
  });

  AppSettings copyWith({
    AudioQuality? quality,
    bool? reduceMotion,
    bool? showTranslation,
    bool? showLosslessBadges,
    bool? enableOnlineLyrics,
    int? crossfadeSeconds,
  }) =>
      AppSettings(
        quality: quality ?? this.quality,
        reduceMotion: reduceMotion ?? this.reduceMotion,
        showTranslation: showTranslation ?? this.showTranslation,
        showLosslessBadges: showLosslessBadges ?? this.showLosslessBadges,
        enableOnlineLyrics: enableOnlineLyrics ?? this.enableOnlineLyrics,
        crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
      );
}
