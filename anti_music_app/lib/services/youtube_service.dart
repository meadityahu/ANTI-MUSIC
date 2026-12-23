// ANTI MUSIC — Cross-platform music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';

class YouTubeService {
  /// Fetches official video metadata via YouTube's public oEmbed endpoint.
  static Future<YouTubeEntry> resolve(String rawInput) async {
    final videoId = YouTubeEntry.extractVideoId(rawInput);
    if (videoId == null) {
      throw const FormatException(
        'Enter a valid YouTube / YouTube Music link or 11-character video ID.',
      );
    }

    final defaultThumb = 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';
    try {
      final watch = 'https://www.youtube.com/watch?v=$videoId';
      final uri = Uri.parse('https://www.youtube.com/oembed').replace(
        queryParameters: {'url': watch, 'format': 'json'},
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final json =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return YouTubeEntry(
          videoId: videoId,
          title: (json['title'] as String?)?.trim().isNotEmpty == true
              ? (json['title'] as String).trim()
              : 'YouTube Video ($videoId)',
          author: (json['author_name'] as String?)?.trim().isNotEmpty == true
              ? (json['author_name'] as String).trim()
              : 'YouTube',
          thumbnailUrl: (json['thumbnail_url'] as String?) ?? defaultThumb,
        );
      }
    } catch (_) {
      // Fallback below when offline or oEmbed unavailable
    }

    return YouTubeEntry(
      videoId: videoId,
      title: 'YouTube Video ($videoId)',
      author: 'YouTube',
      thumbnailUrl: defaultThumb,
    );
  }
}
