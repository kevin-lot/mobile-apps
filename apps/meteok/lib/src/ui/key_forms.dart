/// The form of a key, for the settings, and the words of its source.
library;

import 'package:shared_ui/key_form.dart';

import '../api_key.dart';
import '../key_source.dart';

extension KeySourceWords on KeySource {
  /// Where the user gets the key.
  String get help => switch (this) {
    .portal =>
      'Get a free key at portail-api.meteofrance.fr. Subscribe to AROME '
          'and AROME-PI first, then make the key. It stays on this phone, '
          'encrypted.',
    .rainbow =>
      'Get a free key at developer.rainbow.ai, with no bank card. It '
          'stays on this phone, encrypted.',
  };

  /// The title of the form, and of its line in the settings.
  String get title => '$label API key';

  /// What is missing without the key.
  String get without => switch (this) {
    .portal =>
      'no rain on the maps of +24 h and +48 h, no temperature now, '
          'no temperature map',
    .rainbow => 'no forecast',
  };
}

/// The form of the key kept in [store].
KeyDialog keyForm(ApiKeyStore<ApiKey> store) => KeyDialog(
  fields: [
    KeyField(allowed: ApiKey.characters, label: 'Key', value: store.key?.value),
  ],
  help: store.source.help,
  onRemove: store.key == null ? null : store.remove,
  onSave: (values) => store.save(values.single),
  title: store.source.title,
);
