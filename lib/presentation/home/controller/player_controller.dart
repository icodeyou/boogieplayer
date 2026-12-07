import 'dart:async';
import 'dart:math';

import 'package:boogieplayer/core/audio/audio_providers.dart';
import 'package:boogieplayer/core/log/log.dart';
import 'package:boogieplayer/domain/entity/mode.dart';
import 'package:boogieplayer/domain/entity/song.dart';
import 'package:boogieplayer/presentation/home/controller/favorite_controller.dart';
import 'package:boogieplayer/presentation/home/controller/home_controller.dart';
import 'package:boogieplayer/presentation/home/controller/player_state.dart';
import 'package:boogieplayer/shared/constants/app_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart' hide PlayerState;

/// The whole player: what is playing, at which tempo, and what comes next.
///
/// A recording has its own tempo, so playing it at the tempo of a mode means
/// changing its playback speed by `chosen tempo / recorded tempo`.
class PlayerController extends Notifier<PlayerState> {
  static final provider = NotifierProvider<PlayerController, PlayerState>(
    PlayerController.new,
  );

  /// Position in the recording, in the recording's own time.
  static final positionProvider = StreamProvider<Duration>(
    (ref) => ref.watch(AudioProviders.player).positionStream,
  );

  final _random = Random();

  /// Songs still to come while shuffling: none repeats until all have played.
  List<Song> _bag = [];

  /// Songs already played, for "previous".
  List<Song> _history = [];

  /// When "previous" was last pressed on the current song.
  DateTime? _lastPreviousAt;

  AudioPlayer? _attachedAudio;

  @override
  PlayerState build() => const PlayerState();

  AudioPlayer get _audio {
    final audio = ref.read(AudioProviders.player);
    if (!identical(audio, _attachedAudio)) {
      _attachedAudio = audio;
      final completion = audio.processingStateStream.listen((processing) {
        if (processing == ProcessingState.completed) {
          next();
        }
      });
      final failure = audio.playbackEventStream.listen(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          'Playback of song ${state.song?.id} failed'.logError(
            error: error,
            stackTrace: stackTrace,
          );
          state = state.copyWith(playing: false, failed: true);
        },
      );
      ref.onDispose(completion.cancel);
      ref.onDispose(failure.cancel);
    }
    return audio;
  }

  /// The songs a queue walks through. A favorites queue left empty falls back
  /// to the whole repertoire, so the music never dead-ends.
  List<Song> _songs(Repertoire repertoire, PlayQueue queue) {
    final all = [
      for (final song in ref.read(HomeController.provider).value ?? <Song>[])
        if (song.repertoire == repertoire) song,
    ];
    if (queue == PlayQueue.all) {
      return all;
    }
    final favorites = ref.read(FavoriteController.provider);
    final favoriteSongs = [
      for (final song in all)
        if (favorites.contains(song.id)) song,
    ];
    return favoriteSongs.isEmpty ? all : favoriteSongs;
  }

  void setTempo(Mode mode, int value) {
    final tempo = value.clamp(mode.minTempo, mode.maxTempo);
    if (tempo == state.tempo(mode)) {
      return;
    }
    state = state.copyWith(tempos: {...state.tempos, mode: tempo});
    if (mode == state.mode && state.song != null) {
      unawaited(_applyRate());
    }
  }

  Future<void> play(Mode mode, Song song, {PlayQueue queue = PlayQueue.all}) {
    final current = state.mode;
    final previous = state.song;
    if (current == null || current.repertoire != mode.repertoire) {
      _bag = [];
      _history = [];
    } else if (previous != null && previous != song) {
      _history.add(previous);
    }
    if (queue != state.queue) {
      _bag = [];
      state = state.copyWith(queue: queue);
    }
    return _load(mode, song);
  }

  /// Starts the mode without choosing a song: a random one when shuffling,
  /// else the first.
  Future<void> playAny(Mode mode, {PlayQueue queue = PlayQueue.all}) async {
    final songs = _songs(mode.repertoire, queue);
    if (songs.isEmpty) {
      'No ${mode.repertoire.name} song to play in ${mode.name}'.logWarning();
      return;
    }
    final song = state.shuffle
        ? songs[_random.nextInt(songs.length)]
        : songs[0];
    await play(mode, song, queue: queue);
  }

  Future<void> toggle() async {
    final mode = state.mode;
    final song = state.song;
    if (mode == null || song == null) {
      return;
    }
    if (state.playing) {
      state = state.copyWith(playing: false);
      await _audio.pause();
      return;
    }
    if (state.failed) {
      await _load(mode, song);
      return;
    }
    state = state.copyWith(playing: true);
    unawaited(_audio.play());
  }

  Future<void> next() async {
    final mode = state.mode;
    final song = state.song;
    if (mode == null || song == null) {
      return;
    }
    final songs = _songs(mode.repertoire, state.queue);
    if (songs.isEmpty) {
      return;
    }
    final Song upcoming;
    if (state.shuffle) {
      // A song un-hearted while shuffling favorites leaves the bag.
      _bag.retainWhere(songs.contains);
      if (_bag.isEmpty) {
        _bag = songs.where((other) => other != song).toList();
      }
      upcoming = _bag.isEmpty
          ? song
          : _bag.removeAt(_random.nextInt(_bag.length));
    } else {
      upcoming = songs[(songs.indexOf(song) + 1) % songs.length];
    }
    _history.add(song);
    await _load(mode, upcoming);
  }

  /// Back to the start of the song. Pressed again soon after, back to the
  /// song before (and so on, press after press).
  Future<void> previous() async {
    final mode = state.mode;
    final song = state.song;
    if (mode == null || song == null) {
      return;
    }
    final now = DateTime.now();
    final last = _lastPreviousAt;
    final again =
        last != null && now.difference(last) < AppConstants.previousAgainWindow;
    Song? before;
    if (again) {
      if (_history.isNotEmpty) {
        before = _history.removeLast();
      } else if (!state.shuffle) {
        final songs = _songs(mode.repertoire, state.queue);
        if (songs.isNotEmpty) {
          before =
              songs[(songs.indexOf(song) - 1 + songs.length) % songs.length];
        }
      }
    }
    if (before != null && before != song) {
      await _load(mode, before);
    } else {
      await seek(0);
    }
    _lastPreviousAt = now;
  }

  Future<void> seek(double fraction) async {
    final song = state.song;
    if (song == null) {
      return;
    }
    final duration = _audio.duration ?? song.duration;
    try {
      await _audio.seek(duration * fraction.clamp(0, 1).toDouble());
    } catch (error, stackTrace) {
      'Failed to seek in song ${song.id}'.logWarning(
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void toggleShuffle() {
    _bag = [];
    state = state.copyWith(shuffle: !state.shuffle);
  }

  Future<void> _applyRate() async {
    try {
      await _audio.setSpeed(state.rate);
    } catch (error, stackTrace) {
      'Failed to set the speed of song ${state.song?.id} to ${state.rate}'
          .logWarning(error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _load(Mode mode, Song song) async {
    _bag.remove(song);
    // A new song: the next press on "previous" restarts it.
    _lastPreviousAt = null;
    state = state.copyWith(
      mode: mode,
      song: song,
      playing: true,
      failed: false,
    );
    final audio = _audio;
    try {
      if (kIsWeb) {
        // just_audio_web caches sources by id, and just_audio wraps every URL
        // in a playlist whose id never changes: without disposing the web
        // player first, every song after the first replays the first one.
        await audio.stop();
      }
      await audio.setUrl(song.url);
      if (state.song != song) {
        return;
      }
      await audio.setSpeed(state.rate);
      unawaited(audio.play());
      final tempo = state.tempo(mode);
      final queue = state.queue.name;
      'Song ${song.id} started in ${mode.name} at $tempo bars/min from $queue'
          .logInfo;
    } catch (error, stackTrace) {
      if (state.song != song) {
        // Another song was picked while this one was still loading.
        'Loading of song ${song.id} was interrupted'.logWarning(
          error: error,
          stackTrace: stackTrace,
        );
        return;
      }
      'Failed to play song ${song.id}'.logError(
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(playing: false, failed: true);
    }
  }
}
