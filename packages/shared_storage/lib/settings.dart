/// Small user choices kept across runs: see [Settings].
library;

import 'package:shared_preferences/shared_preferences.dart';

/// On/off choices and small texts (JSON), by key.
abstract interface class Settings {
  /// Every choice, for a backup.
  Future<Map<String, Object?>> getAll();
  Future<bool?> getBool(String key);
  Future<String?> getString(String key);

  /// Removes every choice, then writes [values]: a restore.
  Future<void> replaceAll(Map<String, Object?> values);
  Future<void> setBool(String key, bool value);
  Future<void> setString(String key, String value);
}

/// In memory: tests.
class MemorySettings implements Settings {
  final values = <String, Object>{};

  @override
  Future<Map<String, Object?>> getAll() async => Map.of(values);

  @override
  Future<bool?> getBool(String key) async => values[key] as bool?;

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<void> replaceAll(Map<String, Object?> values) async {
    this.values
      ..clear()
      ..addAll({
        for (final MapEntry(:key, :value) in values.entries) key: ?value,
      });
  }

  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;

  @override
  Future<void> setString(String key, String value) async => values[key] = value;
}

class SharedPreferencesSettings implements Settings {
  SharedPreferencesSettings({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<Map<String, Object?>> getAll() => _preferences.getAll();

  @override
  Future<bool?> getBool(String key) => _preferences.getBool(key);

  @override
  Future<String?> getString(String key) => _preferences.getString(key);

  @override
  Future<void> replaceAll(Map<String, Object?> values) async {
    await _preferences.clear();
    for (final MapEntry(:key, :value) in values.entries) {
      await switch (value) {
        final bool v => _preferences.setBool(key, v),
        final double v => _preferences.setDouble(key, v),
        final int v => _preferences.setInt(key, v),
        // JSON gives a list of strings as a List<dynamic>.
        final List<Object?> v => _preferences.setStringList(key, v.cast()),
        final String v => _preferences.setString(key, v),
        _ => Future<void>.value(),
      };
    }
  }

  @override
  Future<void> setBool(String key, bool value) =>
      _preferences.setBool(key, value);

  @override
  Future<void> setString(String key, String value) =>
      _preferences.setString(key, value);
}
