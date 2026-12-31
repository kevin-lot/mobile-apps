/// How each podcast plays, its speed and its gain boost: see
/// [PodcastSoundStore].
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_storage/settings.dart';

import '../models/addresses.dart';

/// The speed of an episode: 1 is the speed of its recording.
extension type const PlaybackSpeed._(double value) implements Object {
  factory PlaybackSpeed(double value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must be more than 0'));
  }

  static const normal = PlaybackSpeed._(1);

  static PlaybackSpeed? tryParse(double? value) {
    return value == null || !value.isFinite || value <= 0 ? null : PlaybackSpeed._(value);
  }
}

/// The gain added to a quiet podcast. The more, the more a loud passage may
/// distort.
enum BoostLevel {
  off(0),
  light(5),
  medium(10),
  strong(15);

  const BoostLevel(this.db);

  final int db;

  /// Null when no level has this gain.
  static BoostLevel? ofDb(int? db) {
    return values.where((level) => level.db == db).firstOrNull;
  }
}

/// How one podcast plays.
@immutable
class PodcastSound {
  const PodcastSound({
    this.boost = BoostLevel.off,
    this.speed = PlaybackSpeed.normal,
  });

  factory PodcastSound.fromJson(Map<String, Object?> json) {
    return PodcastSound(
      boost: BoostLevel.ofDb((json['boostDb'] as num?)?.toInt()) ?? BoostLevel.off,
      speed: PlaybackSpeed.tryParse((json['speed'] as num?)?.toDouble()) ?? PlaybackSpeed.normal,
    );
  }

  final BoostLevel boost;
  final PlaybackSpeed speed;

  @override
  int get hashCode {
    return Object.hash(speed, boost);
  }

  bool get isDefault {
    return speed == PlaybackSpeed.normal && boost == BoostLevel.off;
  }

  PodcastSound copyWith({
    BoostLevel? boost,
    PlaybackSpeed? speed,
  }) {
    return PodcastSound(
      boost: boost ?? this.boost,
      speed: speed ?? this.speed,
    );
  }

  Map<String, Object> toJson() {
    return {'boostDb': boost.db, 'speed': speed.value};
  }

  @override
  bool operator ==(Object other) {
    return other is PodcastSound && other.speed == speed && other.boost == boost;
  }
}

/// The speed and boost of each podcast, kept across runs. A change while a
/// podcast plays is kept for it; others play at 1×, without boost.
class PodcastSoundStore extends ChangeNotifier {
  PodcastSoundStore(this._settings);

  static const _key = SettingKey('playback.perPodcast');

  final _byFeed = <FeedUrl, PodcastSound>{};

  final Settings _settings;

  /// Loads the saved choices. Call once at startup.
  Future<void> load() async {
    final saved = await _settings.getString(_key);
    if (saved == null) return;
    try {
      final json = jsonDecode(saved) as Map<String, Object?>;
      _byFeed
        ..clear()
        ..addAll({
          for (final MapEntry(:key, :value) in json.entries)
            if (value case final Map<String, Object?> sound) ?FeedUrl.tryParse(key): PodcastSound.fromJson(sound),
        });
    } on FormatException catch (e) {
      debugPrint('Podcast sounds unreadable, reset: $e');
    }
    notifyListeners();
  }

  PodcastSound of(FeedUrl feedUrl) {
    return _byFeed[feedUrl] ?? const PodcastSound();
  }

  Future<void> setBoost(
    FeedUrl feedUrl,
    BoostLevel boost,
  ) {
    return _set(
      feedUrl,
      of(feedUrl).copyWith(boost: boost),
    );
  }

  Future<void> setSpeed(
    FeedUrl feedUrl,
    PlaybackSpeed speed,
  ) {
    return _set(
      feedUrl,
      of(feedUrl).copyWith(speed: speed),
    );
  }

  Future<void> _set(
    FeedUrl feedUrl,
    PodcastSound sound,
  ) async {
    if (of(feedUrl) == sound) return;
    // Back to the defaults: nothing to keep.
    _byFeed.remove(feedUrl);
    if (!sound.isDefault) _byFeed[feedUrl] = sound;
    notifyListeners();
    await _settings.setString(
      _key,
      jsonEncode({
        for (final MapEntry(:key, :value) in _byFeed.entries) key.toString(): value.toJson(),
      }),
    );
  }
}
