/// Google Cast through the official SDK: see [GoogleCaster].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chrome_cast/flutter_chrome_cast.dart';
import 'package:shared_result/result.dart';

import '../models/podcast_episode.dart';
import 'caster.dart';

/// The speakers of the network, driven by the Cast SDK of Google.
class GoogleCaster extends Caster {
  static const _connectTimeout = Duration(seconds: 20);

  final _subscriptions = <StreamSubscription<Object?>>[];
  List<CastTarget> _targets = const [];
  final Map<SpeakerId, GoogleCastDevice> _devices = {};

  /// The episode is loaded, and did not play yet.
  bool _isFirstPlay = false;

  bool _playing = false;

  /// The last command was [play], not [pause].
  bool _wantsPlay = false;

  Duration _position = Duration.zero;

  /// Right after a load, speakers report position 0 for a moment: not where the
  /// episode is, when it started or the user went further in.
  DateTime _ignoreZeroUntil = DateTime.fromMillisecondsSinceEpoch(0);

  CastTarget? _castingTo;
  Duration? _duration;
  PodcastEpisode? _item;

  /// The last load, until the cast stops: an older one has nothing to change.
  Object? _load;

  CastTarget? _pending;
  double? _volume;

  @override
  CastTarget? get castingTo {
    return _castingTo;
  }

  @override
  Duration? get duration {
    return _duration;
  }

  @override
  bool get isConnecting {
    return _pending != null;
  }

  @override
  bool get isPlaying {
    return _playing;
  }

  @override
  PodcastEpisode? get item {
    return _castingTo == null ? null : _item;
  }

  @override
  Duration get position {
    return _position;
  }

  @override
  List<CastTarget> get targets {
    return _targets;
  }

  @override
  double? get volume {
    return _volume;
  }

  @override
  Future<Result<void, EpisodeNotCast>> cast(
    CastTarget target,
    PodcastEpisode item,
    Duration from,
  ) async {
    final device = _devices[target.id];
    // The speaker left the network after the list was shown.
    if (device == null) return const Err(EpisodeNotCast('Speaker gone'));
    if (!canCast(item)) {
      throw ArgumentError('Not castable: a file on the phone');
    }
    final load = _load = Object();
    _pending = target;
    // The one before leaves the speaker: the next positions are not its own.
    _item = null;
    _position = from;
    notifyListeners();
    try {
      final sessions = GoogleCastSessionManager.instance;
      if (sessions.connectionState != GoogleCastConnectState.connected) {
        await sessions.startSessionWithDevice(device);
        // The session is reported while still connecting; a load sent
        // before the receiver app is up is silently dropped by the SDK.
        await sessions.currentSessionStream
            .firstWhere((s) => s?.connectionState == GoogleCastConnectState.connected)
            .timeout(_connectTimeout);
      }
      if (!identical(_load, load)) return const Err(.cancelled());
      final media = GoogleCastRemoteMediaClient.instance;
      final PodcastEpisode(:episode, :podcast) = item;
      final contentId = episode.audioUrl.toString();
      final before = media.mediaStatus?.mediaInformation?.contentId;
      // The load itself reports nothing: a status with the new media does.
      // Not the first one of the stream: it is from before the load.
      final loaded = media.mediaStatusStream
          .skip(1)
          .firstWhere(
            (s) =>
                s?.playerState != CastMediaPlayerState.idle &&
                hasLoaded(
                  s?.mediaInformation?.contentId,
                  asked: contentId,
                  before: before,
                ),
          )
          .timeout(_connectTimeout);
      await media.loadMedia(
        GoogleCastMediaInformationAndroid(
          contentId: contentId,
          contentType: episode.mimeType ?? 'audio/mpeg',
          contentUrl: episode.audioUrl.value,
          duration: episode.duration,
          metadata: GoogleCastGenericMediaMetadata(
            images: [
              if (item.artworkUrl case final art? when !art.isOnDevice) GoogleCastImage(url: art.value),
            ],
            subtitle: podcast.title,
            title: episode.title,
          ),
          streamType: CastMediaStreamType.buffered,
        ),
        autoPlay: false,
        playPosition: from,
      );
      await loaded;
      if (!identical(_load, load)) return const Err(.cancelled());
      _castingTo = target;
      _item = item;
      _moveTo(from);
      _duration = episode.duration;
      _isFirstPlay = true;
      // Now: a seek of the user goes to the speaker from here.
      notifyListeners();
      return const Ok(null);
    } on PlatformException catch (e) {
      return await _leave(e, load);
    } on TimeoutException catch (e) {
      return await _leave(e, load);
    } finally {
      // The answer of an older load: the last one is still pending.
      if (_load == null || identical(_load, load)) {
        _pending = null;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  /// Sets up the SDK with the default media receiver.
  Future<void> init() async {
    await GoogleCastContext.instance.setSharedInstanceWithOptions(
      GoogleCastOptionsAndroid(
        appId: GoogleCastDiscoveryCriteria.kDefaultApplicationId,
        stopCastingOnAppTerminated: true,
      ),
    );
    _subscriptions
      ..add(
        GoogleCastDiscoveryManager.instance.devicesStream.listen((devices) {
          // Kept after discovery stops (which reports no devices): the
          // picked speaker must still be known when casting starts.
          _devices.addEntries(devices.map((d) => MapEntry(SpeakerId(d.deviceID), d)));
          _targets = [
            for (final d in devices)
              CastTarget(
                id: SpeakerId(d.deviceID),
                model: d.modelName,
                name: d.friendlyName,
              ),
          ];
          notifyListeners();
        }),
      )
      ..add(
        GoogleCastSessionManager.instance.currentSessionStream.listen((s) {
          _volume = s?.currentDeviceVolume ?? _volume;
          if (s == null && _castingTo != null) {
            _castingTo = null; // Ended from the speaker or another phone.
            _load = null;
          }
          notifyListeners();
        }),
      )
      ..add(
        GoogleCastRemoteMediaClient.instance.mediaStatusStream.listen((s) {
          final state = s?.playerState;
          _playing = state == CastMediaPlayerState.playing || state == CastMediaPlayerState.buffering;
          _duration = s?.mediaInformation?.duration ?? _duration;
          debugPrint('Cast status: $state ${s?.idleReason}');
          if (state == CastMediaPlayerState.idle && s?.idleReason == GoogleCastMediaIdleReason.finished) {
            if (item case final ended?) {
              // Once: the next load replaces it.
              _item = null;
              reportFinished(ended);
            }
          }
          notifyListeners();
        }),
      )
      ..add(
        GoogleCastRemoteMediaClient.instance.playerPositionStream.listen((p) {
          // Of the episode before, during a load; or the 0 of a speaker that
          // someone stopped.
          final media = GoogleCastRemoteMediaClient.instance.mediaStatus;
          final state = media?.playerState ?? CastMediaPlayerState.idle;
          if (_item == null || state == CastMediaPlayerState.idle) return;
          if (p == Duration.zero && DateTime.now().isBefore(_ignoreZeroUntil)) {
            return;
          }
          _position = p;
          notifyListeners();
        }),
      );
  }

  @override
  Future<void> pause() {
    _wantsPlay = false;
    return GoogleCastRemoteMediaClient.instance.pause();
  }

  @override
  Future<void> play() async {
    final media = GoogleCastRemoteMediaClient.instance;
    final load = _load;
    final isFirstPlay = _isFirstPlay;
    _isFirstPlay = false;
    _wantsPlay = true;
    await media.play();
    if (!isFirstPlay) return;
    // Some receivers do not start after a load: seek and play again.
    final started = await media.mediaStatusStream
        .firstWhere((s) => s?.playerState == CastMediaPlayerState.playing)
        .timeout(
          const Duration(seconds: 4),
          onTimeout: () => null,
        );
    if (started != null || !_wantsPlay || !identical(_load, load)) return;
    final at = _position;
    debugPrint('Cast: not playing after load, seeking to $at and playing');
    if (at > Duration.zero) await seekTo(at);
    await media.play();
  }

  @override
  Future<void> seekTo(Duration position) async {
    // The speaker tells it later: a second seek counts from here.
    _moveTo(position);
    notifyListeners();
    await GoogleCastRemoteMediaClient.instance.seek(
      GoogleCastMediaSeekOption(
        position: position,
      ),
    );
  }

  @override
  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    GoogleCastSessionManager.instance.setDeviceVolume(clamped);
    _volume = clamped;
    notifyListeners();
  }

  @override
  Future<void> startDiscovery() {
    return GoogleCastDiscoveryManager.instance.startDiscovery();
  }

  @override
  Future<void> stopCasting() async {
    _load = null;
    await GoogleCastSessionManager.instance.endSessionAndStopCasting();
    _castingTo = null;
    _item = null;
    _playing = false;
    notifyListeners();
  }

  @override
  Future<void> stopDiscovery() {
    return GoogleCastDiscoveryManager.instance.stopDiscovery();
  }

  /// Leaves the speaker as it was, after [exception] in [load].
  Future<Result<void, EpisodeNotCast>> _leave(
    Exception exception,
    Object load,
  ) async {
    if (!identical(_load, load)) return const Err(.cancelled());
    await GoogleCastSessionManager.instance.endSessionAndStopCasting();
    _castingTo = null;
    _item = null;
    _playing = false;
    return Err(EpisodeNotCast('$exception'));
  }

  /// The episode is at [position] before the speaker tells it.
  void _moveTo(Duration position) {
    _position = position;
    if (position == Duration.zero) return;
    _ignoreZeroUntil = DateTime.now().add(const Duration(seconds: 10));
  }
}
