/// The key of the API portal of Météo-France, that the user enters in the
/// settings: see [PortalKeyStore].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_preferences/shared_preferences.dart';

/// The key of the portal, for the rain maps (AROME, AROME-PI). It has only
/// characters that an HTTP header accepts: the error of a header shows it.
@immutable
class PortalKey {
  const PortalKey._(this.value);

  static final characters = RegExp('[!-~]');

  /// The secret: only for the header of a request, and for the form.
  final String value;

  @override
  int get hashCode => value.hashCode;

  /// The key in [text], without the characters that it cannot have. Null
  /// when nothing stays.
  static PortalKey? of(String text) {
    final value = characters.allMatches(text).map((match) => match[0]).join();
    return value.isEmpty ? null : PortalKey._(value);
  }

  /// Never the value: a log or an error can show this text.
  @override
  String toString() => 'PortalKey(hidden)';

  @override
  bool operator ==(Object other) => other is PortalKey && other.value == value;
}

/// The key of the user, in the private storage of the app. Never in the
/// code: anyone with the APK could read it.
class PortalKeyStore extends ChangeNotifier {
  PortalKeyStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _name = 'meteo_france_portal_key';

  PortalKey? _key;

  final SharedPreferencesAsync _preferences;

  /// Null while none is entered.
  PortalKey? get key => _key;

  /// Reads the stored key. A key that the storage cannot read is not there:
  /// the app starts, and the user enters it again.
  Future<void> load() async {
    _key = PortalKey.of(await _stored() ?? '');
    notifyListeners();
  }

  /// Forgets the key.
  Future<void> remove() async {
    await _preferences.remove(_name);
    _key = null;
    notifyListeners();
  }

  /// Keeps the key in [text]. With no key in it, it removes the old one.
  Future<void> save(String text) async {
    final key = PortalKey.of(text);
    if (key == null) return remove();
    await _preferences.setString(_name, key.value);
    _key = key;
    notifyListeners();
  }

  Future<String?> _stored() async {
    try {
      return await _preferences.getString(_name);
    } on PlatformException {
      return null;
    }
  }
}
