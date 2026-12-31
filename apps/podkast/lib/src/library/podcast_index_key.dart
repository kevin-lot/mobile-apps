/// The Podcast Index key and secret, entered in the settings: see
/// [PodcastIndexKeyStore].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_storage/secret_storage.dart';

import '../data/podcast_index_credentials.dart';

/// The user's own Podcast Index key and secret. Never in the code: anyone
/// with the APK could read them.
class PodcastIndexKeyStore extends ChangeNotifier {
  PodcastIndexKeyStore(this._storage);

  static const _keyName = SecretName('podcast_index_key');
  static const _secretName = SecretName('podcast_index_secret');

  PodcastIndexCredentials? _credentials;
  final SecretStorage _storage;

  /// The key and secret, null while none are entered.
  PodcastIndexCredentials? get credentials {
    return _credentials;
  }

  static PodcastIndexCredentials? _parsed({
    required String? apiKey,
    required String? apiSecret,
  }) {
    final key = PodcastIndexKey.tryParse(apiKey);
    final secret = PodcastIndexSecret.tryParse(apiSecret);
    if (key == null || secret == null) return null;
    return PodcastIndexCredentials(apiKey: key, apiSecret: secret);
  }

  /// Forgets the key and secret.
  Future<void> clear() async {
    await _storage.delete(_keyName);
    await _storage.delete(_secretName);
    _credentials = null;
    notifyListeners();
  }

  /// Reads the stored key and secret. Storage that cannot be read (its
  /// Keystore key lost, after a restore to another phone) counts as none.
  Future<void> load() async {
    try {
      // Future.wait, not a record's wait: the error comes as it is, not in
      // a ParallelWaitError.
      final [key, secret] = await Future.wait([
        _storage.read(_keyName),
        _storage.read(_secretName),
      ]);
      _credentials = _parsed(apiKey: key, apiSecret: secret);
    } on PlatformException catch (e) {
      debugPrint('Podcast Index key not readable: ${e.message}');
      _credentials = null;
    }
    notifyListeners();
  }

  /// Keeps [apiKey] and [apiSecret]. When one is empty, forgets the old ones.
  Future<void> save({
    required String apiKey,
    required String apiSecret,
  }) async {
    final credentials = _parsed(apiKey: apiKey, apiSecret: apiSecret);
    if (credentials == null) return clear();
    await _storage.write(_keyName, credentials.apiKey.value);
    await _storage.write(_secretName, credentials.apiSecret.value);
    _credentials = credentials;
    notifyListeners();
  }
}
