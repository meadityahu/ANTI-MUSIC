// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class StorageService {
  static const _keyServer = 'anti_music.server';
  static const _keyQuality = 'anti_music.quality';
  static const _keyReduceMotion = 'anti_music.reduce_motion';
  static const _keyShowTranslation = 'anti_music.show_translation';
  static const _keyShowLossless = 'anti_music.show_lossless';
  static const _keyOnlineLyrics = 'anti_music.online_lyrics';
  static const _keyCrossfade = 'anti_music.crossfade';
  static const _keyLocalFolders = 'anti_music.local_folders';
  static const _keyLocalFiles = 'anti_music.local_files';
  static const _keyLocalStarred = 'anti_music.local_starred';
  static const _keyYouTubeEntries = 'anti_music.youtube_entries';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  ServerConfig? loadServerConfig() {
    final raw = _prefs.getString(_keyServer);
    if (raw == null || raw.isEmpty) return null;
    try {
      return ServerConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveServerConfig(ServerConfig config) async {
    await _prefs.setString(_keyServer, jsonEncode(config.toJson()));
  }

  Future<void> clearServerConfig() async {
    await _prefs.remove(_keyServer);
  }

  List<String> loadLocalFolders() =>
      _prefs.getStringList(_keyLocalFolders) ?? const [];

  Future<void> saveLocalFolders(List<String> folders) =>
      _prefs.setStringList(_keyLocalFolders, folders);

  List<String> loadLocalFiles() =>
      _prefs.getStringList(_keyLocalFiles) ?? const [];

  Future<void> saveLocalFiles(List<String> files) =>
      _prefs.setStringList(_keyLocalFiles, files);

  Set<String> loadLocalStarred() =>
      (_prefs.getStringList(_keyLocalStarred) ?? const []).toSet();

  Future<void> saveLocalStarred(Set<String> ids) =>
      _prefs.setStringList(_keyLocalStarred, ids.toList());

  List<YouTubeEntry> loadYouTubeEntries() {
    final raw = _prefs.getString(_keyYouTubeEntries);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => YouTubeEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveYouTubeEntries(List<YouTubeEntry> entries) =>
      _prefs.setString(
        _keyYouTubeEntries,
        jsonEncode(entries.map((e) => e.toJson()).toList()),
      );

  AppSettings loadSettings() {
    final qualityIndex = _prefs.getInt(_keyQuality) ?? 0;
    final quality =
        (qualityIndex >= 0 && qualityIndex < AudioQuality.values.length)
            ? AudioQuality.values[qualityIndex]
            : AudioQuality.lossless;
    return AppSettings(
      quality: quality,
      reduceMotion: _prefs.getBool(_keyReduceMotion) ?? false,
      showTranslation: _prefs.getBool(_keyShowTranslation) ?? true,
      showLosslessBadges: _prefs.getBool(_keyShowLossless) ?? true,
      enableOnlineLyrics: _prefs.getBool(_keyOnlineLyrics) ?? true,
      crossfadeSeconds: _prefs.getInt(_keyCrossfade) ?? 0,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setInt(_keyQuality, settings.quality.index);
    await _prefs.setBool(_keyReduceMotion, settings.reduceMotion);
    await _prefs.setBool(_keyShowTranslation, settings.showTranslation);
    await _prefs.setBool(_keyShowLossless, settings.showLosslessBadges);
    await _prefs.setBool(_keyOnlineLyrics, settings.enableOnlineLyrics);
    await _prefs.setInt(_keyCrossfade, settings.crossfadeSeconds);
  }
}
