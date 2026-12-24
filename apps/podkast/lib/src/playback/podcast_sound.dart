/// How each podcast plays, its speed and its gain boost: see
/// [PodcastSoundStore].
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_storage/settings.dart';

import '../models/addresses.dart';

/// The boosts offered, in dB: off, then louder and louder (and the more,
/// the more a loud passage may distort).
const boostLevels = [0, 5, 10, 15];

/// How one podcast plays.
@immutable
class PodcastSound {
  const PodcastSound({this.boostDb = 0, this.speed = 1.0});

  factory PodcastSound.fromJson(Map<String, Object?> json) => PodcastSound(
    boostDb: (json['boostDb'] as num?)?.toInt() ?? 0,
    speed: (json['speed'] as num?)?.toDouble() ?? 1.0,
  );

  /// Gain added to quiet podcasts, in dB; 0: none.
  final int boostDb;

  final double speed;

  @override
  int get hashCode => Object.hash(speed, boostDb);

  bool get isDefault => speed == 1.0 && boostDb == 0;

  PodcastSound copyWith({int? boostDb, double? speed}) => PodcastSound(
    boostDb: boostDb ?? this.boostDb,
    speed: speed ?? this.speed,
  );

  Map<String, Object> toJson() => {'boostDb': boostDb, 'speed': speed};

  @override
  bool operator ==(Object other) =>
      other is PodcastSound && other.speed == speed && other.boostDb == boostDb;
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
            ?FeedUrl.tryParse(key): PodcastSound.fromJson(
              value! as Map<String, Object?>,
            ),
        });
    } on FormatException catch (e) {
      debugPrint('Podcast sounds unreadable, reset: $e');
    }
    notifyListeners();
  }

  PodcastSound of(FeedUrl feedUrl) => _byFeed[feedUrl] ?? const PodcastSound();

  Future<void> setBoost(FeedUrl feedUrl, int boostDb) =>
      _set(feedUrl, of(feedUrl).copyWith(boostDb: boostDb));

  Future<void> setSpeed(FeedUrl feedUrl, double speed) =>
      _set(feedUrl, of(feedUrl).copyWith(speed: speed));

  Future<void> _set(FeedUrl feedUrl, PodcastSound sound) async {
    if (of(feedUrl) == sound) return;
    // Back to the defaults: nothing to keep.
    _byFeed.remove(feedUrl);
    if (!sound.isDefault) _byFeed[feedUrl] = sound;
    notifyListeners();
    await _settings.setString(
      _key,
      jsonEncode({
        for (final MapEntry(:key, :value) in _byFeed.entries)
          key.toString(): value.toJson(),
      }),
    );
  }
}
