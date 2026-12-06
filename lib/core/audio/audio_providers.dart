import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

class AudioProviders {
  /// The single audio player of the app, created the first time a song plays.
  static final player = Provider<AudioPlayer>((ref) {
    final player = AudioPlayer();
    ref.onDispose(player.dispose);
    return player;
  });
}
