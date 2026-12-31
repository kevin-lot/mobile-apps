/// Small user choices kept across runs: see [Settings].
library;

import 'package:shared_preferences/shared_preferences.dart';

/// The name of a choice in the storage. With another one, the user would lose
/// the choice.
extension type const SettingKey(String value) {}

/// On/off choices and small texts (JSON), by key.
abstract interface class Settings {
  /// Every choice, for a backup.
  Future<Map<SettingKey, Object?>> getAll();
  Future<bool?> getBool(SettingKey key);
  Future<String?> getString(SettingKey key);

  /// Removes every choice, then writes [values]: a restore.
  Future<void> replaceAll(Map<SettingKey, Object?> values);
  Future<void> setBool(
    SettingKey key,
    bool value,
  );
  Future<void> setString(
    SettingKey key,
    String value,
  );
}

/// In memory: tests.
class MemorySettings implements Settings {
  final values = <SettingKey, Object>{};

  @override
  Future<Map<SettingKey, Object?>> getAll() async {
    return Map.of(values);
  }

  @override
  Future<bool?> getBool(SettingKey key) async {
    return values[key] as bool?;
  }

  @override
  Future<String?> getString(SettingKey key) async {
    return values[key] as String?;
  }

  @override
  Future<void> replaceAll(Map<SettingKey, Object?> values) async {
    this.values
      ..clear()
      ..addAll({
        for (final MapEntry(:key, :value) in values.entries) key: ?value,
      });
  }

  @override
  Future<void> setBool(
    SettingKey key,
    bool value,
  ) async {
    values[key] = value;
  }

  @override
  Future<void> setString(
    SettingKey key,
    String value,
  ) async {
    values[key] = value;
  }
}

class SharedPreferencesSettings implements Settings {
  SharedPreferencesSettings({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<Map<SettingKey, Object?>> getAll() async {
    return {
      for (final MapEntry(:key, :value) in (await _preferences.getAll()).entries) SettingKey(key): value,
    };
  }

  @override
  Future<bool?> getBool(SettingKey key) {
    return _preferences.getBool(key.value);
  }

  @override
  Future<String?> getString(SettingKey key) {
    return _preferences.getString(key.value);
  }

  @override
  Future<void> replaceAll(Map<SettingKey, Object?> values) async {
    await _preferences.clear();
    for (final MapEntry(:key, :value) in values.entries) {
      await switch (value) {
        final bool v => _preferences.setBool(key.value, v),
        final double v => _preferences.setDouble(key.value, v),
        final int v => _preferences.setInt(key.value, v),
        // JSON gives a list of strings as a List<dynamic>.
        final List<Object?> v => _preferences.setStringList(key.value, v.cast()),
        final String v => _preferences.setString(key.value, v),
        _ => Future<void>.value(),
      };
    }
  }

  @override
  Future<void> setBool(
    SettingKey key,
    bool value,
  ) {
    return _preferences.setBool(key.value, value);
  }

  @override
  Future<void> setString(
    SettingKey key,
    String value,
  ) {
    return _preferences.setString(key.value, value);
  }
}
