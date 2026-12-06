import 'package:boogieplayer/data/source/api/dto/song/song_dto.dart';
import 'package:boogieplayer/domain/entity/song.dart';

/// Maps the [SongDto] wire model to the domain [Song] entity.
class SongEntityConverter {
  const SongEntityConverter._();

  static Song fromDto(SongDto dto, {required String baseUrl}) => Song(
    id: dto.id,
    title: dto.title,
    artist: dto.artist,
    speed: Speed.values.byName(dto.speed),
    tempo: dto.tempo,
    durationMs: dto.durationMs,
    url: '$baseUrl/${dto.file}',
  );
}
