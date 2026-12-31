/// The keys of the sources, that the user enters in the settings: see
/// [ApiKeyStore].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_storage/secret_storage.dart';

import 'key_source.dart';

/// The key of a source. It has only characters that an HTTP header accepts:
/// the error of a header shows it.
@immutable
sealed class ApiKey {
  const ApiKey._(this.value);

  static final characters = RegExp('[!-~]');

  /// The secret: only for the header of a request, and for the storage.
  final String value;

  KeySource get source;

  @override
  int get hashCode {
    return Object.hash(runtimeType, value);
  }

  /// What a request needs to show the key.
  Map<String, String> get headers {
    return {source.header: value};
  }

  /// The characters of [text] that a key can have. Null when nothing stays.
  static String? _cleaned(String text) {
    final value = characters.allMatches(text).map((match) => match[0]).join();
    return value.isEmpty ? null : value;
  }

  /// Never the value: a log or an error can show this text.
  @override
  String toString() {
    return '$runtimeType(hidden)';
  }

  @override
  bool operator ==(Object other) {
    return other is ApiKey && other.runtimeType == runtimeType && other.value == value;
  }
}

/// The key of the API portal of Météo-France: the maps, and the temperature of
/// now.
final class PortalKey extends ApiKey {
  const PortalKey._(super.value) : super._();

  @override
  KeySource get source {
    return .portal;
  }

  static PortalKey? tryParse(String text) {
    return switch (ApiKey._cleaned(text)) {
      final value? => PortalKey._(value),
      null => null,
    };
  }
}

/// The key of Rainbow: the forecasts, and the map of now.
final class RainbowKey extends ApiKey {
  const RainbowKey._(super.value) : super._();

  @override
  KeySource get source {
    return .rainbow;
  }

  static RainbowKey? tryParse(String text) {
    return switch (ApiKey._cleaned(text)) {
      final value? => RainbowKey._(value),
      null => null,
    };
  }
}

/// A key of the user, in the encrypted storage of the device. Never in the
/// code: anyone with the APK could read it.
class ApiKeyStore<K extends ApiKey> extends ChangeNotifier {
  ApiKeyStore._({
    required this.source,
    required this._parse,
    required this._storage,
  });

  final KeySource source;

  K? _key;
  final K? Function(String text) _parse;

  final SecretStorage _storage;

  /// Null while none is entered.
  K? get key {
    return _key;
  }

  static ApiKeyStore<PortalKey> portal(SecretStorage storage) {
    return ApiKeyStore._(
      parse: PortalKey.tryParse,
      source: .portal,
      storage: storage,
    );
  }

  static ApiKeyStore<RainbowKey> rainbow(SecretStorage storage) {
    return ApiKeyStore._(
      parse: RainbowKey.tryParse,
      source: .rainbow,
      storage: storage,
    );
  }

  /// Reads the stored key. A key that the storage cannot read (its Keystore
  /// key is lost) is not there: the app starts, and the user enters it again.
  Future<void> load() async {
    _key = _parse(await _stored() ?? '');
    notifyListeners();
  }

  /// Forgets the key.
  Future<void> remove() async {
    await _storage.delete(source.stored);
    _key = null;
    notifyListeners();
  }

  /// Keeps the key in [text]. With no key in it, it removes the old one.
  Future<void> save(String text) async {
    final key = _parse(text);
    if (key == null) return remove();
    await _storage.write(source.stored, key.value);
    _key = key;
    notifyListeners();
  }

  Future<String?> _stored() async {
    try {
      return await _storage.read(source.stored);
    } on PlatformException {
      return null;
    }
  }
}
