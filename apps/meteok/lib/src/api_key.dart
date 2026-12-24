/// The keys of the sources, that the user enters in the settings: see
/// [ApiKeyStore].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_storage/secret_storage.dart';

/// The key of a source. It has only characters that an HTTP header accepts:
/// the error of a header shows it.
@immutable
sealed class ApiKey {
  const ApiKey._(this.value);

  static final characters = RegExp('[!-~]');

  /// The secret: only for the header of a request, and for the form.
  final String value;

  @override
  int get hashCode => Object.hash(runtimeType, value);

  /// The characters of [text] that a key can have. Null when nothing stays.
  static String? _cleaned(String text) {
    final value = characters.allMatches(text).map((match) => match[0]).join();
    return value.isEmpty ? null : value;
  }

  /// Never the value: a log or an error can show this text.
  @override
  String toString() => '$runtimeType(hidden)';

  @override
  bool operator ==(Object other) =>
      other is ApiKey &&
      other.runtimeType == runtimeType &&
      other.value == value;
}

/// The key of the API portal of Météo-France: the maps, and the temperature of
/// now.
final class PortalKey extends ApiKey {
  const PortalKey._(super.value) : super._();

  static PortalKey? tryParse(String text) => switch (ApiKey._cleaned(text)) {
    final value? => PortalKey._(value),
    null => null,
  };
}

/// The key of Rainbow: the forecasts, and the map of now.
final class RainbowKey extends ApiKey {
  const RainbowKey._(super.value) : super._();

  static RainbowKey? tryParse(String text) => switch (ApiKey._cleaned(text)) {
    final value? => RainbowKey._(value),
    null => null,
  };
}

/// A key of the user, in the encrypted storage of the device. Never in the
/// code: anyone with the APK could read it.
class ApiKeyStore<K extends ApiKey> extends ChangeNotifier {
  ApiKeyStore._(this._storage, this._name, this._parse);

  K? _key;

  /// Its name in the storage. With another one, the user would lose the key.
  final SecretName _name;

  final K? Function(String text) _parse;

  final SecretStorage _storage;

  /// Null while none is entered.
  K? get key => _key;

  static ApiKeyStore<PortalKey> portal(SecretStorage storage) => ApiKeyStore._(
    storage,
    const SecretName('meteo_france_portal_key'),
    PortalKey.tryParse,
  );

  static ApiKeyStore<RainbowKey> rainbow(SecretStorage storage) =>
      ApiKeyStore._(
        storage,
        const SecretName('rainbow_key'),
        RainbowKey.tryParse,
      );

  /// Reads the stored key. A key that the storage cannot read (its Keystore
  /// key is lost) is not there: the app starts, and the user enters it again.
  Future<void> load() async {
    _key = _parse(await _stored() ?? '');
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
    final key = _parse(text);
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
