import 'package:boogieplayer/core/audio/tempo_audio_platform_stub.dart'
    if (dart.library.js_interop) 'package:boogieplayer/core/audio/tempo_audio_platform_web.dart';

/// On web, makes `just_audio` play through `window.tempoPlayer`, declared in
/// `web/audio/tempo_player.js`, so that a tempo change never interrupts the
/// song. Everywhere else the platform's own player already does it.
///
/// Call it before the first `AudioPlayer` is created.
void registerTempoAudioPlatform() => registerPlatform();
