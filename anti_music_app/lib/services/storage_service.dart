// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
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

  AppSettings loadSettings() {
    final qualityIndex = _prefs.getInt(_keyQuality) ?? 0;
    final quality = (qualityIndex >= 0 && qualityIndex < AudioQuality.values.length)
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
