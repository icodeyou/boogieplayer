import 'package:boogieplayer/domain/entity/mode.dart';
import 'package:boogieplayer/domain/entity/song.dart';

/// Which songs next, previous and shuffle walk through: the whole repertoire
/// of the category, or only its favorites.
enum PlayQueue { all, favorites }

class PlayerState {
  const PlayerState({
    this.tempos = const {},
    this.mode,
    this.song,
    this.playing = false,
    this.shuffle = false,
    this.failed = false,
    this.queue = PlayQueue.all,
  });

  /// The tempo selected in every mode that was changed from its default.
  final Map<Mode, int> tempos;

  /// The mode being played, which sets the tempo of the current song.
  final Mode? mode;
  final Song? song;
  final bool playing;
  final bool shuffle;

  /// Whether the current song could not be played.
  final bool failed;

  final PlayQueue queue;

  int tempo(Mode mode) => tempos[mode] ?? mode.defaultTempo;

  /// How many times faster than recorded the current song is played.
  double get rate {
    final mode = this.mode;
    final song = this.song;
    if (mode == null || song == null) {
      return 1;
    }
    return tempo(mode) / song.tempo;
  }

  PlayerState copyWith({
    Map<Mode, int>? tempos,
    Mode? mode,
    Song? song,
    bool? playing,
    bool? shuffle,
    bool? failed,
    PlayQueue? queue,
  }) => PlayerState(
    tempos: tempos ?? this.tempos,
    mode: mode ?? this.mode,
    song: song ?? this.song,
    playing: playing ?? this.playing,
    shuffle: shuffle ?? this.shuffle,
    failed: failed ?? this.failed,
    queue: queue ?? this.queue,
  );
}
