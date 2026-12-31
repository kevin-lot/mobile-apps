import 'dart:async';

import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

/// A load of the audio at [url], from [position].
extension type const AudioLoad._(({Duration? position, String url}) _value) {
  const AudioLoad({
    required Duration? position,
    required String url,
  }) : this._((position: position, url: url));

  Duration? get position {
    return _value.position;
  }

  String get url {
    return _value.url;
  }
}

class FakeAudioPlayerPlatform extends AudioPlayerPlatform {
  FakeAudioPlayerPlatform(
    super.id,
    this.duration,
  );

  final _events = StreamController<PlaybackEventMessage>.broadcast();

  /// Every load, in order.
  final loads = <AudioLoad>[];

  /// HTTP headers the player was asked to send, per load.
  final loadHeaders = <Map<String, String>?>[];

  Duration _position = Duration.zero;
  ProcessingStateMessage _state = ProcessingStateMessage.idle;

  final Duration duration;

  /// When set, a load waits until it completes, as for a streamed episode.
  Completer<void>? loadGate;

  /// When set, a seek buffers until it completes, as for a streamed episode.
  Completer<void>? seekGate;

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream {
    return _events.stream;
  }

  /// Where the player is: moves on load and seek only.
  Duration get position {
    return _position;
  }

  static UriAudioSourceMessage _uriSourceOf(AudioSourceMessage message) {
    return switch (message) {
      UriAudioSourceMessage() => message,
      ConcatenatingAudioSourceMessage(:final children) => _uriSourceOf(children.single),
      _ => throw UnsupportedError('${message.runtimeType}'),
    };
  }

  /// Simulates a connection too slow: the player waits for data.
  void buffer() {
    _emit(ProcessingStateMessage.buffering);
  }

  /// Simulates reaching the end of the episode.
  void complete() {
    _position = duration;
    _emit(ProcessingStateMessage.completed);
  }

  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async {
    await _events.close();
    return DisposeResponse();
  }

  /// Simulates an error while playing (a connection lost): the native
  /// player stops, and reports the error in its event.
  void fail({
    int code = 0,
    String message = 'Source error',
  }) {
    _emit(
      ProcessingStateMessage.idle,
      code: code,
      message: message,
    );
  }

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    final source = _uriSourceOf(request.audioSourceMessage);
    loads.add(
      AudioLoad(
        position: request.initialPosition,
        url: source.uri,
      ),
    );
    loadHeaders.add(source.headers);
    _position = request.initialPosition ?? Duration.zero;
    if (loadGate case final gate?) {
      _emit(ProcessingStateMessage.loading);
      await gate.future;
    }
    _emit(ProcessingStateMessage.ready);
    return LoadResponse(duration: duration);
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    return PauseResponse();
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    return PlayResponse();
  }

  @override
  Future<SeekResponse> seek(SeekRequest request) async {
    _position = request.position ?? Duration.zero;
    if (seekGate case final gate?) {
      _emit(ProcessingStateMessage.buffering);
      await gate.future;
      _emit(ProcessingStateMessage.ready);
      return SeekResponse();
    }
    _emit(
      _state == ProcessingStateMessage.completed ? ProcessingStateMessage.ready : _state,
    );
    return SeekResponse();
  }

  @override
  Future<SetAndroidAudioAttributesResponse> setAndroidAudioAttributes(SetAndroidAudioAttributesRequest request) async {
    return SetAndroidAudioAttributesResponse();
  }

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async {
    return SetLoopModeResponse();
  }

  @override
  Future<SetShuffleModeResponse> setShuffleMode(SetShuffleModeRequest request) async {
    return SetShuffleModeResponse();
  }

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async {
    return SetSpeedResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async {
    return SetVolumeResponse();
  }

  void _emit(
    ProcessingStateMessage state, {
    int? code,
    String? message,
  }) {
    _state = state;
    _events.add(
      PlaybackEventMessage(
        androidAudioSessionId: null,
        bufferedPosition: duration,
        currentIndex: 0,
        duration: duration,
        errorCode: code,
        errorMessage: message,
        icyMetadata: null,
        processingState: state,
        updatePosition: _position,
        updateTime: DateTime.now(),
      ),
    );
  }
}

/// Stand-in for the native just_audio backend: loading is instant and the
/// position moves only on seek, so tests are deterministic.
class FakeJustAudioPlatform extends JustAudioPlatform {
  FakeJustAudioPlatform({this.duration = const Duration(minutes: 30)});

  final players = <FakeAudioPlayerPlatform>[];

  final Duration duration;

  FakeAudioPlayerPlatform get player {
    return players.single;
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(DisposePlayerRequest request) async {
    return DisposePlayerResponse();
  }

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final player = FakeAudioPlayerPlatform(request.id, duration);
    players.add(player);
    return player;
  }
}
