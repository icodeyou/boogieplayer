import 'package:dart_mappable/dart_mappable.dart';

part 'song_dto.mapper.dart';

/// Wire model for a song, shaped exactly like an entry of `catalog.json` in
/// the R2 bucket.
@MappableClass(caseStyle: CaseStyle.snakeCase)
class SongDto with SongDtoMappable {
  const SongDto({
    required this.id,
    required this.title,
    required this.artist,
    required this.repertoire,
    required this.tempo,
    required this.durationMs,
    required this.file,
  });

  final String id;
  final String title;
  final String artist;
  final String repertoire;
  final int tempo;
  final int durationMs;

  /// Key of the recording in the bucket.
  final String file;

  static SongDto fromMap(Map<String, Object?> map) =>
      SongDtoMapper.fromMap(map);

  static const fromJson = SongDtoMapper.fromJson;
}
