/// The "up next" queue, run by the player: see [QueueControl].
library;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../models/podcast_episode.dart';
import 'queue_store.dart';

/// The episodes after the current one, kept in [queueStore]. An episode is in
/// it at most once, and never while it is in the player.
mixin QueueControl on BaseAudioHandler {
  final _upNext = ValueNotifier<List<PodcastEpisode>>(const []);

  /// The episode in the player, if any.
  @protected
  PodcastEpisode? get inPlayer;

  /// Where the queue is kept across restarts.
  @protected
  QueueStore get queueStore;

  /// See `Playback.upNext`.
  ValueListenable<List<PodcastEpisode>> get upNext {
    return _upNext;
  }

  /// Each episode at most once, and never the one in the player.
  static List<PodcastEpisode> _unique(
    Iterable<PodcastEpisode> items, {
    PodcastEpisode? playing,
  }) {
    final seen = <PodcastEpisode>{?playing};
    return [
      for (final item in items)
        if (seen.add(item)) item,
    ];
  }

  /// Tells the system what changed: its "next" control depends on the
  /// queue.
  @protected
  void broadcastState();

  /// Plays [item] now: see `Playback.playEpisode`.
  Future<void> playEpisode(PodcastEpisode item);

  /// Loads and plays [item] without reordering the queue.
  @protected
  Future<void> switchTo(PodcastEpisode item);

  /// See `Playback.addToQueue`.
  Future<void> addToQueue(PodcastEpisode item) async {
    // Nothing in the player: no point queueing, play it.
    if (inPlayer == null) return playEpisode(item);
    if (item == inPlayer) return;
    await setQueue([..._upNext.value.where((i) => i != item), item]);
  }

  /// See `Playback.clearQueue`.
  Future<void> clearQueue() {
    return setQueue(const []);
  }

  /// See `Playback.moveInQueue`.
  Future<void> moveInQueue({
    required int from,
    required int to,
  }) async {
    final items = [..._upNext.value];
    if (from < 0 || from >= items.length) return;
    final item = items.removeAt(from);
    items.insert(to.clamp(0, items.length), item);
    await setQueue(items);
  }

  /// See `Playback.playFromQueue`.
  Future<void> playFromQueue(int index) async {
    if (index < 0 || index >= _upNext.value.length) return;
    final picked = _upNext.value[index];
    // Same as starting it from a list: out of the queue, current goes first.
    await playEpisode(picked);
  }

  /// See `Playback.playNext`.
  Future<void> playNext(PodcastEpisode item) async {
    if (inPlayer == null) return playEpisode(item);
    if (item == inPlayer) return;
    await setQueue([item, ..._upNext.value.where((i) => i != item)]);
  }

  /// See `Playback.removeFromQueue`.
  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= _upNext.value.length) return;
    await setQueue([..._upNext.value]..removeAt(index));
  }

  @override
  Future<void> skipToNext() async {
    if (_upNext.value.isEmpty) return;
    final next = _upNext.value.first;
    // Moving on: the current episode doesn't go back in the queue.
    await switchTo(next);
  }

  @protected
  void disposeQueue() {
    _upNext.dispose();
  }

  /// The queue saved by a previous run, shown again (not saved again).
  @protected
  void restoreQueue(Iterable<PodcastEpisode> saved) {
    _upNext.value = List.unmodifiable(_unique(saved, playing: inPlayer));
  }

  /// Sets and saves the queue. [playing] is the episode that will be in the
  /// player (by default the current one): it never stays in the queue.
  @protected
  Future<void> setQueue(
    List<PodcastEpisode> items, {
    PodcastEpisode? playing,
  }) async {
    final queue = _unique(items, playing: playing ?? inPlayer);
    _upNext.value = List.unmodifiable(queue);
    broadcastState();
    await queueStore.save(queue);
  }
}
