import 'dart:convert';
import 'dart:io';

import 'package:boogieplayer/data/source/api/dto/song/song_dto.dart';
import 'package:boogieplayer/shared/constants/app_constants.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Reads the song catalog from the public Cloudflare R2 bucket.
class SongApiClient {
  SongApiClient({required this._client});
  final http.Client _client;

  static final provider = Provider<SongApiClient>((ref) {
    final client = http.Client();
    ref.onDispose(client.close);
    return SongApiClient(client: client);
  });

  String get baseUrl {
    if (AppConstants.r2PublicUrl.isEmpty) {
      throw StateError(
        'R2_PUBLIC_URL is not defined, run the app with '
        '--dart-define-from-file=api_keys.json',
      );
    }
    return AppConstants.r2PublicUrl;
  }

  Future<List<SongDto>> fetchCatalog() async {
    final uri = Uri.parse('$baseUrl/catalog.json');
    final response = await _client.get(uri);
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'GET /catalog.json failed (${response.statusCode})',
        uri: uri,
      );
    }
    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
    final songs = body['songs']! as List<Object?>;
    return songs
        .whereType<Map<String, Object?>>()
        .map(SongDto.fromMap)
        .toList();
  }
}
