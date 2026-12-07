import 'dart:async';
import 'dart:js_interop';

import 'package:boogieplayer/core/log/log.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

void registerPlatform() {
  final player = _jsTempoPlayer;
  if (player == null || !player.supported) {
    'Tempo player unavailable, falling back to the audio element'.logWarning();
    return;
  }
  JustAudioPlatform.instance = _TempoAudioPlatform(player);
  'Tempo player registered'.logInfo;
}

@JS('tempoPlayer')
external _JsTempoPlayer? get _jsTempoPlayer;

extension type _JsTempoPlayer._(JSObject _) implements JSObject {
  external bool get supported;
  external double get position;
  external JSFunction? get onPosition;
  external set onPosition(JSFunction? callback);
  external JSFunction? get onEnded;
  external set onEnded(JSFunction? callback);
  external JSFunction? get onError;
  external set onError(JSFunction? callback);
  external JSPromise<JSNumber> load(String url);
  external void unload();
  external void play();
  external void pause();
  external void seek(double seconds);
  external void setTempo(double value);
  external void setVolume(double value);
}

Duration _seconds(double seconds) =>
    Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round());

class _TempoAudioPlatform extends JustAudioPlatform {
  _TempoAudioPlatform(this._js);

  final _JsTempoPlayer _js;
  final _players = <String, _TempoAudioPlayer>{};

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async =>
      _players[request.id] = _TempoAudioPlayer(request.id, _js);

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async {
    await _players.remove(request.id)?.dispose(DisposeRequest());
    return DisposePlayerResponse();
  }

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(
    DisposeAllPlayersRequest request,
  ) async {
    for (final player in _players.values) {
      await player.dispose(DisposeRequest());
    }
    _players.clear();
    return DisposeAllPlayersResponse();
  }
}

/// One `just_audio` player. The page has a single `window.tempoPlayer`: it
/// belongs to the player that loaded a song last.
class _TempoAudioPlayer extends AudioPlayerPlatform {
  _TempoAudioPlayer(super.id, this._js);

  static _TempoAudioPlayer? _owner;

  final _JsTempoPlayer _js;
  final _events = StreamController<PlaybackEventMessage>.broadcast();

  ProcessingStateMessage _processing = ProcessingStateMessage.idle;
  Duration? _duration;
  bool _playing = false;

  bool get _owns => identical(_owner, this);

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  void _broadcast({String? error}) {
    if (_events.isClosed) {
      return;
    }
    final duration = _duration;
    var position = _owns ? _seconds(_js.position) : Duration.zero;
    if (duration != null && position > duration) {
      position = duration;
    }
    _events.add(
      PlaybackEventMessage(
        processingState: _processing,
        updateTime: DateTime.now(),
        updatePosition: position,
        bufferedPosition: duration ?? Duration.zero,
        duration: duration,
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
        errorCode: error == null ? null : 0,
        errorMessage: error,
      ),
    );
  }

  void _own() {
    _owner = this;
    _js
      ..onPosition = ((double _) => _broadcast()).toJS
      ..onEnded = (() {
        _processing = ProcessingStateMessage.completed;
        _broadcast();
      }).toJS
      ..onError = ((String message) {
        _processing = ProcessingStateMessage.idle;
        _broadcast(error: message);
      }).toJS;
  }

  static String? _uri(AudioSourceMessage source, int index) {
    if (source is UriAudioSourceMessage) {
      return source.uri;
    }
    if (source is ConcatenatingAudioSourceMessage) {
      final children = source.children;
      if (children.isEmpty) {
        return null;
      }
      return _uri(children[index.clamp(0, children.length - 1)], 0);
    }
    return null;
  }

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    final uri = _uri(request.audioSourceMessage, request.initialIndex ?? 0);
    if (uri == null) {
      throw PlatformException(
        code: 'unsupported',
        message: 'Only a single song by URL can be played',
      );
    }
    _own();
    _duration = null;
    _processing = ProcessingStateMessage.loading;
    _broadcast();
    final double seconds;
    try {
      seconds = (await _js.load(uri).toDart).toDartDouble;
    } catch (error) {
      // A `DOMException` prints as "<name>: <message>".
      final aborted = '$error'.startsWith('AbortError');
      if (_owns && !aborted) {
        _processing = ProcessingStateMessage.idle;
        _broadcast();
      }
      throw PlatformException(
        code: aborted ? 'abort' : 'load',
        message: aborted
            ? 'Loading interrupted'
            : 'Failed to load $uri: $error',
      );
    }
    _duration = _seconds(seconds);
    final initialPosition = request.initialPosition;
    if (initialPosition != null && initialPosition > Duration.zero) {
      _js.seek(initialPosition.inMicroseconds / Duration.microsecondsPerSecond);
    }
    _processing = ProcessingStateMessage.ready;
    if (_playing) {
      _js.play();
    }
    _broadcast();
    return LoadResponse(duration: _duration);
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    _playing = true;
    if (_owns) {
      _js.play();
    }
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    _playing = false;
    if (_owns) {
      _js.pause();
    }
    return PauseResponse();
  }

  @override
  Future<SeekResponse> seek(SeekRequest request) async {
    final position = request.position;
    if (_owns && position != null) {
      _js.seek(position.inMicroseconds / Duration.microsecondsPerSecond);
      if (_processing == ProcessingStateMessage.completed) {
        _processing = ProcessingStateMessage.ready;
        if (_playing) {
          _js.play();
        }
      }
      _broadcast();
    }
    return SeekResponse();
  }

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async {
    _js.setTempo(request.speed);
    return SetSpeedResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async {
    _js.setVolume(request.volume);
    return SetVolumeResponse();
  }

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async => SetShuffleModeResponse();

  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(
    SetShuffleOrderRequest request,
  ) async => SetShuffleOrderResponse();

  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async {
    if (_owns) {
      _owner = null;
      _js
        ..unload()
        ..onPosition = null
        ..onEnded = null
        ..onError = null;
    }
    await _events.close();
    return DisposeResponse();
  }
}
