import 'package:boogieplayer/domain/entity/mode.dart';
import 'package:boogieplayer/domain/entity/song.dart';

class PlayerState {
  const PlayerState({
    this.tempos = const {},
    this.mode,
    this.song,
    this.playing = false,
    this.shuffle = false,
    this.failed = false,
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
  }) => PlayerState(
    tempos: tempos ?? this.tempos,
    mode: mode ?? this.mode,
    song: song ?? this.song,
    playing: playing ?? this.playing,
    shuffle: shuffle ?? this.shuffle,
    failed: failed ?? this.failed,
  );
}
