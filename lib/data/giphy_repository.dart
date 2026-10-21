import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// ข้อมูล GIF ที่จำเป็นสำหรับแสดงตัวอย่างและส่งเข้าไปในคอมเมนต์
class GiphyGif {
  const GiphyGif({required this.previewUrl, required this.fullUrl});

  final String previewUrl;
  final String fullUrl;

  factory GiphyGif.fromJson(Map<String, dynamic> json) {
    final images = json['images'] as Map<String, dynamic>? ?? {};
    final preview = images['fixed_width_small'] as Map<String, dynamic>? ?? {};
    final original = images['original'] as Map<String, dynamic>? ?? {};
    return GiphyGif(
      previewUrl: preview['url'] as String? ?? original['url'] as String? ?? '',
      fullUrl: original['url'] as String? ?? '',
    );
  }
}

/// เรียก GIPHY Trending/Search API จาก client ตามข้อกำหนดของ GIPHY
/// ใช้ API key แบบ public ที่กำหนดใน .env (ไม่ใช่ secret key)
class GiphyRepository {
  GiphyRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _baseUrl = 'https://api.giphy.com/v1/gifs';
  static const _limit = 30;

  void dispose() => _client.close();

  Future<List<GiphyGif>> trending() => _request('trending');

  Future<List<GiphyGif>> search(String query) => _request(
    'search',
    query: query.trim(),
  );

  Future<List<GiphyGif>> _request(String endpoint, {String? query}) async {
    final apiKey = dotenv.env['GIPHY_API_KEY']?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      throw const GiphyConfigurationException(
        'ยังไม่ได้ตั้งค่า GIPHY_API_KEY ในไฟล์ .env',
      );
    }

    final uri = Uri.parse('$_baseUrl/$endpoint').replace(
      queryParameters: {
        'api_key': apiKey,
        'limit': '$_limit',
        'rating': 'g',
        'lang': 'th',
        if (query != null) 'q': query,
      },
    );
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('โหลด GIF จาก GIPHY ไม่สำเร็จ (${response.statusCode})');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final data = payload['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(GiphyGif.fromJson)
        .where((gif) => gif.previewUrl.isNotEmpty && gif.fullUrl.isNotEmpty)
        .toList();
  }
}

class GiphyConfigurationException implements Exception {
  const GiphyConfigurationException(this.message);
  final String message;

  @override
  String toString() => message;
}
