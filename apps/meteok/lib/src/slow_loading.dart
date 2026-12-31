/// The setting "Slow loading": the loading animations stay long enough to see
/// them.
library;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_storage/settings.dart';

/// On: each loading animation stays at least [shortest]. Off at first: it ends
/// with its data.
class SlowLoading extends Notifier<bool> {
  /// [_stored] is the value from [stored], read before the first screen.
  SlowLoading(
    this._settings, [
    this._stored = false,
  ]);

  static const shortest = Duration(seconds: 4);

  static const _name = SettingKey('slow_loading');

  final Settings _settings;

  final bool _stored;

  /// The value of the last start. One that the storage cannot read is off.
  static Future<bool> stored(Settings settings) async {
    try {
      return await settings.getBool(_name) ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  bool build() {
    return _stored;
  }

  /// Changes the setting, and keeps it for the next start.
  Future<void> change({required bool on}) async {
    state = on;
    try {
      await _settings.setBool(_name, on);
    } on PlatformException {
      // The setting holds until the app closes.
    }
  }
}
