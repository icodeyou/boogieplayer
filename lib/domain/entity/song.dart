import 'package:dart_mappable/dart_mappable.dart';

part 'song.mapper.dart';

/// The two families of songs. Tempos are in bars per minute.
@MappableEnum()
enum Speed {
  slow(minTempo: 20, maxTempo: 40),
  fast(minTempo: 40, maxTempo: 60);

  const Speed({required this.minTempo, required this.maxTempo});

  /// Bounds of the free tempo choice.
  final int minTempo;
  final int maxTempo;
}

/// Domain entity for a recording. Pure of any wire format.
@MappableClass()
class Song with SongMappable {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.speed,
    required this.tempo,
    required this.durationMs,
    required this.url,
  });

  final String id;
  final String title;
  final String artist;
  final Speed speed;

  /// Tempo of the recording as it was made, in bars per minute. Playing it at
  /// another tempo means playing it `chosen / tempo` times faster.
  final int tempo;

  /// Length of the recording at its original tempo.
  final int durationMs;

  final String url;

  Duration get duration => Duration(milliseconds: durationMs);
}
