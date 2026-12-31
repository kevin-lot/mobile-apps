import 'dart:async';

import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:just_audio/just_audio.dart';
import 'package:shared_storage/settings.dart' show MemorySettings;

import '../models/addresses.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import 'audio_player.dart';
import 'listening_history.dart';
import 'media_item.dart';
import 'next_preloader.dart';
import 'playback.dart';
import 'playback_errors.dart';
import 'playback_failure.dart';
import 'podcast_sound.dart';
import 'progress_tracking.dart';
import 'queue_control.dart';
import 'queue_store.dart';
import 'remote_volume.dart';
import 'sleep_timer.dart';

/// The file of the app's copy of an image. Null when it does not open.
typedef ArtworkFile = Future<File?> Function(ArtworkUrl artwork);

/// Where to play an episode from: a downloaded file, or its URL.
typedef AudioUriResolver = AudioUrl Function(PodcastEpisode item);

/// Bridges just_audio to `audio_service` (system media controls) and to
/// [Playback]. The queue methods are in [QueueControl].
class PodkastAudioHandler extends BaseAudioHandler
    with
        SeekHandler,
        RemoteVolumeRouting,
        QueueControl,
        PlaybackErrors,
        ProgressTracking
    implements Playback {
  PodkastAudioHandler({
    required this.history,
    AudioUriResolver? audioUriFor,
    LoudnessBoost? boost,
    AudioPlayer? player,
    this.preloadBefore = const Duration(minutes: 10),
    QueueStore? queueStore,
    SleepTimer? sleepTimer,
    PodcastSoundStore? sounds,
    this.stopAfterPause = const Duration(minutes: 15),
    this._artworkFile,
    this._preloader,
  }) : sleepTimer = sleepTimer ?? SleepTimer(),
       sounds = sounds ?? PodcastSoundStore(MemorySettings()),
       _boost = boost ?? const NoLoudnessBoost(),
       _player = player ?? createAudioPlayer(),
       queueStore = queueStore ?? InMemoryQueueStore(),
       _audioUriFor = audioUriFor ?? ((item) => item.episode.audioUrl) {
    _subscriptions = [
      _player.playbackEventStream.listen(
        (_) => _broadcast(),
        onError: onPlayerError,
      ),
      // Errors while playing (a connection lost mid-episode): since
      // just_audio 0.10 they come here, not as playbackEventStream errors.
      _player.errorStream.listen(onPlaybackError),
      _player.playingStream.listen((playing) {
        _broadcast();
        _stopLater(playing: playing);
      }),
      // Each podcast's speed, set as its episode loads: shown at once.
      _player.speedStream.listen((_) => _broadcast()),
      _player.durationStream.listen(_onDuration),
      _player.positionStream.listen(_onPosition),
    ];
  }

  late final List<StreamSubscription<Object?>> _subscriptions;

  /// The episode in [nowPlaying] was restored and not loaded in the player.
  bool _needsLoad = false;

  final _nowPlaying = ValueNotifier<PodcastEpisode?>(null);
  final _status = ValueNotifier(const PlaybackStatus());
  final _position = ValueNotifier(Duration.zero);

  /// Whether the episode plays once loaded. A pause during its load says no.
  bool _playsOnceLoaded = false;

  @override
  final ListeningHistory history;

  /// How long before the end of the episode the next one is fetched.
  final Duration preloadBefore;

  @override
  final QueueStore queueStore;

  /// Told before each seek and each change of speed. Off in an empty player.
  final SleepTimer sleepTimer;

  @override
  final PodcastSoundStore sounds;

  /// After this pause, the player stops and leaves the foreground, as Android
  /// expects. The episode stays in the mini player.
  final Duration stopAfterPause;

  final ArtworkFile? _artworkFile;
  final AudioUriResolver _audioUriFor;
  final LoudnessBoost _boost;
  Timer? _pauseTimer;
  final AudioPlayer _player;

  /// Fetches the next queued episode before its turn, if set.
  final NextPreloader? _preloader;

  /// The last seek in the loaded episode, until the player has done it. Null
  /// for a new episode: at the end of one, Android never finishes its seek.
  Object? _seek;

  /// Where play starts after a seek before load: near the end, the saved
  /// progress would count as played and start over.
  Duration? _seekedBeforeLoad;

  @override
  PodcastEpisode? get inPlayer => _nowPlaying.value;

  @override
  Duration? get knownDuration => _status.value.duration;

  @override
  ValueListenable<PodcastEpisode?> get nowPlaying => _nowPlaying;

  @override
  ValueListenable<Duration> get position => _position;

  @override
  ValueListenable<PlaybackStatus> get status => _status;

  @override
  AudioPlayer get timedPlayer => _player;

  @override
  void broadcastState() => _broadcast();

  @override
  Future<void> changeSpeed(PlaybackSpeed speed) async {
    if (_nowPlaying.value case final current?) {
      await sounds.setSpeed(current.podcast.feedUrl, speed);
    }
    _moveSleepTimer(position: _position.value, speed: speed);
    await _player.setSpeed(speed.value);
  }

  Future<void> dispose() async {
    _pauseTimer?.cancel();
    await saveProgress();
    disposeQueue();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    _nowPlaying.dispose();
    _status.dispose();
    _position.dispose();
  }

  @override
  void fail(PlaybackFailure failure) {
    // Play tries to load it again.
    _needsLoad = _nowPlaying.value != null;
    _seek = null;
    _status.value = _status.value.copyWith(
      error: failure,
      phase: PlayerPhase.idle,
      playing: false,
      seeking: false,
    );
    playbackState.add(
      playbackState.value.copyWith(
        errorMessage: failure.message,
        playing: false,
        processingState: AudioProcessingState.error,
      ),
    );
  }

  @override
  Future<void> fastForward() => seekBy(fastForwardInterval);

  /// Restores the queue and the episode of the player. The episode shows
  /// paused at its position; it loads only when played.
  Future<void> loadQueue() async {
    final saved = await queueStore.load();
    final current = await queueStore.loadCurrent();
    if (current != null && _nowPlaying.value == null) {
      _nowPlaying.value = current;
      _showPaused(current);
    }
    restoreQueue(saved);
    _broadcast();
  }

  @override
  Future<void> markPlayed(PodcastEpisode item) async {
    if (_nowPlaying.value != item) {
      return history.markPlayed(item);
    }
    // Out of the player first: saving its position on the way out would
    // undo "played".
    await _leavePlayer();
    await history.markPlayed(item);
    // Marked now: do not wait for the speaker.
    if (remotePlayer case final speaker?) {
      unawaited(speaker.replaceWith(_nowPlaying.value));
    }
  }

  @override
  Future<void> pause() async {
    _playsOnceLoaded = false;
    await _player.pause();
    await saveProgress();
  }

  /// `AudioPlayer.play` completes only at a pause, so do not wait. An episode
  /// played to its end starts again, from any control.
  @override
  Future<void> play() async {
    _playsOnceLoaded = true;
    final current = _nowPlaying.value;
    if (current != null && (_needsLoad || playsRemotely)) {
      return switchTo(current);
    }
    if (_status.value.phase == PlayerPhase.completed) {
      await _player.seek(Duration.zero);
    }
    unawaited(_player.play());
  }

  @override
  Future<void> playEpisode(PodcastEpisode next) async {
    final current = _nowPlaying.value;
    // Started by the user over another episode: that one goes first in the
    // queue, to resume after (and `next` leaves the queue).
    if (current != null && current != next && !_isFinished(current)) {
      await setQueue([current, ...upNext.value], playing: next);
    }
    await switchTo(next);
  }

  @override
  Future<void> rewind() => seekBy(-rewindInterval);

  @override
  Future<void> seek(Duration position) async {
    _moveSleepTimer(position: position, speed: _status.value.speed);
    if (_needsLoad) return _seekBeforeLoad(position);
    await _seekLoaded(position);
    await saveProgress();
  }

  @override
  Future<void> seekBy(Duration offset) {
    // Not loaded: the empty player is at 0, or still has the episode before.
    final known = _status.value.duration;
    final duration = _needsLoad ? known : _player.duration ?? known;
    var target = (_needsLoad ? _position.value : _player.position) + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration != null && target > duration) target = duration;
    return seek(target);
  }

  @override
  Future<void> setBoost(BoostLevel boost) async {
    if (_nowPlaying.value case final current?) {
      await sounds.setBoost(current.podcast.feedUrl, boost);
    }
    await _boost.setGain(boost);
  }

  /// From the controls of the system.
  @override
  Future<void> setSpeed(double speed) async {
    if (PlaybackSpeed.tryParse(speed) case final speed?) {
      await changeSpeed(speed);
    }
  }

  /// The system's "stop", such as a swiped notification: releases the player
  /// and the service. The episode stays in the mini player, as after a restart.
  @override
  Future<void> stop() async {
    await saveProgress();
    await _player.stop();
    if (_nowPlaying.value case final current?) _showPaused(current);
    await super.stop();
  }

  /// Loads and plays [next], on the speaker during a cast. The queue keeps its
  /// order: its own chaining, "next" and the resume at the start need it.
  @override
  Future<void> switchTo(PodcastEpisode next) async {
    final speaker = remotePlayer;
    if (_nowPlaying.value == next &&
        _status.value.error == null &&
        !_needsLoad) {
      if (speaker != null) return speaker.playEpisode(next);
      return _player.playing ? null : play();
    }
    _playsOnceLoaded = true;
    final resumeAt = await _replaceLoading(next);
    if (speaker != null) {
      // Not awaited: the speaker does not wait. With no episode loaded on the
      // phone, Android takes away the notification and the volume keys.
      unawaited(_load(next, resumeAt));
      return speaker.playEpisode(next);
    }
    if (!await _load(next, resumeAt) || !_playsOnceLoaded) return;
    await play();
    await recordStart(next, position: resumeAt ?? Duration.zero);
  }

  /// Gives the system the image of [shown] when it is in the podcasts folder.
  /// The play does not wait for it.
  Future<void> _addFolderArtwork(PodcastEpisode shown) async {
    final artwork = shown.artworkUrl;
    if (artwork == null || !artwork.isInFolder) return;
    final file = await _artworkFile?.call(artwork);
    final item = mediaItem.value;
    // Another episode can be in the player since.
    if (file == null || item == null || _nowPlaying.value != shown) return;
    mediaItem.add(withArtworkFile(item, file));
  }

  /// [podcast]'s speed and boost, on the player.
  Future<void> _applySound(Podcast podcast) async {
    final sound = sounds.of(podcast.feedUrl);
    await _player.setSpeed(sound.speed.value);
    await _boost.setGain(sound.boost);
  }

  void _broadcast() {
    final phase = switch (_player.processingState) {
      ProcessingState.completed => PlayerPhase.completed,
      ProcessingState.idle => PlayerPhase.idle,
      ProcessingState.loading ||
      ProcessingState.buffering => PlayerPhase.loading,
      ProcessingState.ready => PlayerPhase.ready,
    };
    // Keep an error visible until a new episode loads.
    if (_status.value.error != null && phase == PlayerPhase.idle) return;
    _status.value = _status.value.copyWith(
      bufferedPosition: _player.bufferedPosition,
      clearError: phase != PlayerPhase.idle,
      phase: phase,
      playing: _player.playing,
      seeking: switch (phase) {
        PlayerPhase.completed || PlayerPhase.ready => _seek != null,
        PlayerPhase.idle => false,
        PlayerPhase.loading => _status.value.seeking,
      },
      speed: PlaybackSpeed.tryParse(_player.speed),
    );
    if (phase == PlayerPhase.completed) unawaited(_onCompleted());
    // Seeking back after the end makes it a normal listen again.
    if (phase == PlayerPhase.ready) clearCompletion();

    playbackState.add(
      playbackState.value.copyWith(
        androidCompactActionIndices: const [0, 1, 2],
        bufferedPosition: _player.bufferedPosition,
        controls: [
          MediaControl.rewind,
          _player.playing ? MediaControl.pause : MediaControl.play,
          MediaControl.fastForward,
          if (upNext.value.isNotEmpty) MediaControl.skipToNext,
        ],
        playing: _player.playing,
        processingState: switch (phase) {
          PlayerPhase.completed => AudioProcessingState.completed,
          PlayerPhase.idle => AudioProcessingState.idle,
          PlayerPhase.loading => AudioProcessingState.buffering,
          PlayerPhase.ready => AudioProcessingState.ready,
        },
        speed: _player.speed,
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        // Not loaded: the empty player is at 0, not where it will start.
        updatePosition: _needsLoad ? _position.value : _player.position,
      ),
    );
  }

  /// Nothing in the player any more: no mini player, no notification.
  Future<void> _empty() async {
    await saveProgress();
    await _player.stop();
    _needsLoad = false;
    _seekedBeforeLoad = null;
    _nowPlaying.value = null;
    sleepTimer.cancel();
    await queueStore.saveCurrent(null);
    _position.value = Duration.zero;
    _seek = null;
    _status.value = PlaybackStatus(
      speed: PlaybackSpeed.tryParse(_player.speed) ?? PlaybackSpeed.normal,
    );
    mediaItem.add(null);
    await super.stop();
  }

  /// Whether [item] needs no resuming: ended, listened to, or failed.
  bool _isFinished(PodcastEpisode item) {
    final listened = history.progressOf(item);
    if (listened?.isFinished ?? false) return true;
    if (item != _nowPlaying.value) return false;
    final status = _status.value;
    return status.phase == PlayerPhase.completed || status.error != null;
  }

  /// The current episode leaves the player: the next queued one takes its
  /// place, playing if it was playing, paused if not; or the player empties.
  Future<void> _leavePlayer() async {
    if (upNext.value.isEmpty) return _empty();
    if (_player.playing) return skipToNext();
    final next = upNext.value.first;
    if (playsRemotely) {
      // Loaded, as in [switchTo]. The speaker gets it from [markPlayed].
      final resumeAt = await _replaceLoading(next);
      unawaited(_load(next, resumeAt));
      return;
    }
    await saveProgress();
    await _player.stop();
    _nowPlaying.value = next;
    await setQueue(upNext.value.skip(1).toList(), playing: next);
    await queueStore.saveCurrent(next);
    clearCompletion();
    _showPaused(next);
  }

  /// Loads [next], shown by [_replaceLoading]. False when it did not load, or
  /// when another episode took its place.
  Future<bool> _load(PodcastEpisode next, Duration? resumeAt) async {
    final uri = _uriOf(next);
    try {
      await _player.setAudioSource(
        AudioSource.uri(uri.value, tag: mediaItemFor(next)),
        initialPosition: resumeAt,
      );
      // Once loaded: the episode before is still "completed". A speed change
      // would look like a second end, and chain the queue twice.
      await _applySound(next.podcast);
      return true;
    } on PlayerInterruptedException {
      return false; // Another episode was requested while this one was loading.
    } on PlayerException catch (e) {
      onPlayerError(e);
      return false;
    } on PlatformException {
      // From the player of Android.
      fail(const EpisodeNotLoaded());
      return false;
    }
  }

  /// Before a seek to [position], or a change to [speed]. Not during a cast: the
  /// player of the phone is at an old position.
  void _moveSleepTimer({
    required Duration position,
    required PlaybackSpeed speed,
  }) {
    final duration = _status.value.duration;
    if (duration == null || playsRemotely) return;
    sleepTimer.episodeEndsIn(speed.listeningTime(duration - position));
  }

  /// At the end of an episode, marks it played, then chains the next one. Why
  /// it stays "playing": design/podkast/feature/playback-service.md.
  Future<void> _onCompleted() async {
    if (completionRecorded) return;
    final wasPlaying = _player.playing;
    await recordCompletion();
    if (upNext.value.isEmpty) return _empty();
    // A pause during the record stays, from the sleep timer or the user.
    if (wasPlaying && !_player.playing) return;
    await skipToNext();
  }

  void _onDuration(Duration? duration) {
    if (duration == null) return;
    _status.value = _status.value.copyWith(duration: duration);
    final item = mediaItem.value;
    if (item != null && item.duration != duration) {
      mediaItem.add(item.copyWith(duration: duration));
    }
  }

  void _onPosition(Duration position) {
    // Not loaded: the empty player is at 0, not the saved position.
    if (_needsLoad) return;
    _position.value = position;
    saveProgressIfDue();
    _preloadNextIfDue();
  }

  /// Near the end, fetches the next queued episode when it would stream. Stops
  /// a fetch no longer needed.
  void _preloadNextIfDue() {
    final preloader = _preloader;
    if (preloader == null) return;
    final next = upNext.value.firstOrNull;
    final streamed = next != null && !_uriOf(next).isOnDevice;
    if (preloader.fetching case final fetching?
        when !streamed || fetching != next) {
      preloader.cancel();
    }
    final duration = _player.duration ?? _status.value.duration;
    if (next == null || !streamed || duration == null) return;
    // Not once completed: the next one then loads at once, streamed.
    if (!_player.playing ||
        _player.processingState != ProcessingState.ready ||
        duration - _player.position > preloadBefore) {
      return;
    }
    preloader.prepare(next, keep: _nowPlaying.value);
  }

  /// Puts [next] in the player in place of the current episode, for [_load].
  /// Returns where it starts.
  Future<Duration?> _replaceLoading(PodcastEpisode next) async {
    final PodcastEpisode(:episode, :podcast) = next;
    final seeked = _nowPlaying.value == next ? _seekedBeforeLoad : null;
    _needsLoad = false;
    _seekedBeforeLoad = null;

    await saveProgress(); // The episode being replaced, if any.
    if (upNext.value.contains(next)) {
      await setQueue([...upNext.value]..remove(next));
    }

    final resumeAt = seeked ?? history.progressOf(next)?.resumePosition;
    _nowPlaying.value = next;
    unawaited(queueStore.saveCurrent(next));
    clearCompletion();
    _position.value = resumeAt ?? Duration.zero;
    _seek = null;
    _status.value = PlaybackStatus(
      duration: episode.duration,
      phase: PlayerPhase.loading,
      speed: sounds.of(podcast.feedUrl).speed,
    );
    mediaItem.add(mediaItemFor(next));
    unawaited(_addFolderArtwork(next));
    return resumeAt;
  }

  /// Not loaded yet (restored at startup): play starts at [position], kept
  /// for the next start too unless it is at the end.
  Future<void> _seekBeforeLoad(Duration position) async {
    final current = _nowPlaying.value;
    if (current == null) return;
    _seekedBeforeLoad = position;
    _position.value = position;
    _broadcast();
    final duration = _status.value.duration;
    if (EpisodeProgress.reachedEnd(duration: duration, position: position)) {
      return;
    }
    await history.record(current, duration: duration, position: position);
  }

  /// Seeks in the loaded episode. The status says so until the player is ready
  /// again, unless the episode was already loading.
  Future<void> _seekLoaded(Duration position) async {
    final seek = _seek = Object();
    if (!_status.value.isLoading) {
      _status.value = _status.value.copyWith(seeking: true);
    }
    try {
      await _player.seek(position);
    } finally {
      // Not the last one: a newer seek, or a new episode, has the status now.
      if (identical(_seek, seek)) {
        _seek = null;
        // Still buffering: the next event of the player clears it.
        if (_status.value.phase != PlayerPhase.loading) {
          _status.value = _status.value.copyWith(seeking: false);
        }
      }
    }
  }

  /// [current] shown, paused at its saved position, not loaded yet.
  void _showPaused(PodcastEpisode current) {
    final PodcastEpisode(:podcast, :episode) = current;
    final progress = history.progressOf(current);
    _needsLoad = true;
    _seekedBeforeLoad = null;
    _position.value = progress?.resumePosition ?? Duration.zero;
    _seek = null;
    _status.value = PlaybackStatus(
      duration: progress?.duration ?? episode.duration,
      speed: sounds.of(podcast.feedUrl).speed,
    );
    mediaItem.add(mediaItemFor(current));
    unawaited(_addFolderArtwork(current));
    // Its own speed and boost, shown before it's loaded.
    unawaited(_applySound(podcast));
  }

  /// Plans [stop] when playback pauses; playing again cancels it. Not while
  /// a Cast speaker plays: the phone's player waits, paused, to take over.
  void _stopLater({required bool playing}) {
    _pauseTimer?.cancel();
    if (playing || _nowPlaying.value == null || _needsLoad) return;
    _pauseTimer = Timer(stopAfterPause, () {
      if (_player.playing || playsRemotely) return;
      unawaited(stop());
    });
  }

  /// Where [item] plays from: its download, or its fetched file (see
  /// [NextPreloader]), or its URL.
  AudioUrl _uriOf(PodcastEpisode item) {
    final uri = _audioUriFor(item);
    if (uri.isOnDevice) return uri;
    return _preloader?.fileFor(item) ?? uri;
  }
}

/// Starts the background audio service and returns the [Playback].
/// [channelName]: the name of its notifications, in the settings of Android.
Future<PodkastAudioHandler> initPlayback({
  required String channelName,
  required ListeningHistory history,
  required SleepTimer sleepTimer,
  required PodcastSoundStore sounds,
  ArtworkFile? artworkFile,
  AudioUriResolver? audioUriFor,
  NextPreloader? preloader,
  QueueStore? queueStore,
}) async {
  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.speech());

  final handler = await AudioService.init(
    builder: () {
      // Android's loudness enhancer, on the player's audio session.
      final boost = AndroidLoudnessBoost();
      return PodkastAudioHandler(
        artworkFile: artworkFile,
        audioUriFor: audioUriFor,
        boost: boost,
        history: history,
        player: createAudioPlayer(pipeline: boost.pipeline),
        preloader: preloader,
        queueStore: queueStore,
        sleepTimer: sleepTimer,
        sounds: sounds,
      );
    },
    config: AudioServiceConfig(
      androidNotificationChannelId: 'me.kevinlot.podkast.playback',
      androidNotificationChannelName: channelName,
      // Stays in the foreground while paused: Android refuses to start it again
      // from the background, and then no network (design/podkast/feature/playback-service.md).
      androidStopForegroundOnPause: false,
      fastForwardInterval: fastForwardInterval,
      rewindInterval: rewindInterval,
    ),
  );
  await handler.loadQueue();
  return handler;
}
