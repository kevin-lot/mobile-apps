/// The keys of the sources, that the user enters in the settings: see
/// [ApiKeyStore].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_storage/secret_storage.dart';

/// The key of a source. It has only characters that an HTTP header accepts:
/// the error of a header shows it.
@immutable
class ApiKey {
  const ApiKey._(this.value);

  static final characters = RegExp('[!-~]');

  /// The secret: only for the header of a request, and for the form.
  final String value;

  @override
  int get hashCode => value.hashCode;

  /// The key in [text], without the characters that it cannot have. Null
  /// when nothing stays.
  static ApiKey? of(String text) {
    final value = characters.allMatches(text).map((match) => match[0]).join();
    return value.isEmpty ? null : ApiKey._(value);
  }

  /// Never the value: a log or an error can show this text.
  @override
  String toString() => 'ApiKey(hidden)';

  @override
  bool operator ==(Object other) => other is ApiKey && other.value == value;
}

/// A key of the user, in the encrypted storage of the device. Never in the
/// code: anyone with the APK could read it.
class ApiKeyStore extends ChangeNotifier {
  /// The key of the API portal of Météo-France: the maps, and the
  /// temperature of now.
  ApiKeyStore.portal(SecretStorage storage)
    : this._(storage, const SecretName('meteo_france_portal_key'));

  /// The key of Rainbow: the forecasts, and the map of now.
  ApiKeyStore.rainbow(SecretStorage storage)
    : this._(storage, const SecretName('rainbow_key'));

  ApiKeyStore._(this._storage, this._name);

  ApiKey? _key;

  /// Its name in the storage. With another one, the user would lose the key.
  final SecretName _name;

  final SecretStorage _storage;

  /// Null while none is entered.
  ApiKey? get key => _key;

  /// Reads the stored key. A key that the storage cannot read (its Keystore
  /// key is lost) is not there: the app starts, and the user enters it again.
  Future<void> load() async {
    _key = ApiKey.of(await _stored() ?? '');
    notifyListeners();
  }

  /// Forgets the key.
  Future<void> remove() async {
    await _storage.delete(_name);
    _key = null;
    notifyListeners();
  }

  /// Keeps the key in [text]. With no key in it, it removes the old one.
  Future<void> save(String text) async {
    final key = ApiKey.of(text);
    if (key == null) return remove();
    await _storage.write(_name, key.value);
    _key = key;
    notifyListeners();
  }

  Future<String?> _stored() async {
    try {
      return await _storage.read(_name);
    } on PlatformException {
      return null;
    }
  }
}
