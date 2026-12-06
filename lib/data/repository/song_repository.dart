import 'package:boogieplayer/data/source/api/db/song_api_client.dart';
import 'package:boogieplayer/data/source/api/dto/song/song_entity_converter.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SongRepository {
  SongRepository({required this._apiClient});
  final SongApiClient _apiClient;

  static final provider = Provider<SongRepository>(
    (ref) => SongRepository(apiClient: ref.watch(SongApiClient.provider)),
  );

  Future<List<Song>> getSongs() async {
    final dtos = await _apiClient.fetchCatalog();
    final baseUrl = _apiClient.baseUrl;
    return dtos
        .map((dto) => SongEntityConverter.fromDto(dto, baseUrl: baseUrl))
        .toList();
  }
}
