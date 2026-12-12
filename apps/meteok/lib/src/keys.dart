/// The keys of Météo-France that the user enters in the settings: see
/// [MeteoFranceKeys].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_preferences/shared_preferences.dart';

/// One key of Météo-France, and its name in the storage.
enum MeteoFranceKey {
  /// The key of the API portal of Météo-France: the rain maps (AROME, AROME-PI).
  portal('meteo_france_portal_key');

  const MeteoFranceKey(this.storageName);

  final String storageName;
}

/// The keys of the user, in the private storage of the app. Never in the
/// code: anyone with the APK could read them.
class MeteoFranceKeys extends ChangeNotifier {
  MeteoFranceKeys({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final _values = <MeteoFranceKey, String>{};

  final SharedPreferencesAsync _preferences;

  /// Reads the stored keys. A key that the storage cannot read is not there:
  /// the app starts, and the user enters it again.
  Future<void> load() async {
    for (final key in MeteoFranceKey.values) {
      final value = await _stored(key);
      if (value == null || value.isEmpty) continue;
      _values[key] = value;
    }
    notifyListeners();
  }

  /// Forgets [key].
  Future<void> remove(MeteoFranceKey key) async {
    await _preferences.remove(key.storageName);
    _values.remove(key);
    notifyListeners();
  }

  /// Keeps [value] for [key], without the spaces around it. An empty value
  /// removes the key.
  Future<void> save(MeteoFranceKey key, String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return remove(key);
    await _preferences.setString(key.storageName, trimmed);
    _values[key] = trimmed;
    notifyListeners();
  }

  /// The value of [key], null while none is entered.
  String? operator [](MeteoFranceKey key) => _values[key];

  Future<String?> _stored(MeteoFranceKey key) async {
    try {
      return await _preferences.getString(key.storageName);
    } on PlatformException {
      return null;
    }
  }
}
