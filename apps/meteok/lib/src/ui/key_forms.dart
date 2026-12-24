/// The forms of the two keys, for the settings.
library;

import 'package:shared_ui/key_form.dart';

import '../api_key.dart';

/// The title of the form and of the tile of the key of Météo-France.
const portalKeyTitle = 'Météo-France API key';

/// The title of the form and of the tile of the key of Rainbow.
const rainbowKeyTitle = 'Rainbow API key';

/// The form of the key of Météo-France, kept in [store].
KeyDialog portalKeyForm(ApiKeyStore<PortalKey> store) => _form(
  store,
  help:
      'Get a free key at portail-api.meteofrance.fr. Subscribe to AROME '
      'and AROME-PI first, then make the key. It stays on this phone, '
      'encrypted.',
  title: portalKeyTitle,
);

/// The form of the key of Rainbow, kept in [store].
KeyDialog rainbowKeyForm(ApiKeyStore<RainbowKey> store) => _form(
  store,
  help:
      'Get a free key at developer.rainbow.ai, with no bank card. It '
      'stays on this phone, encrypted.',
  title: rainbowKeyTitle,
);

KeyDialog _form(
  ApiKeyStore<ApiKey> store, {
  required String help,
  required String title,
}) => KeyDialog(
  fields: [
    KeyField(allowed: ApiKey.characters, label: 'Key', value: store.key?.value),
  ],
  help: help,
  onRemove: store.key == null ? null : store.remove,
  onSave: (values) => store.save(values.single),
  title: title,
);
