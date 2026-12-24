/// The Podcast Index key in the settings: see [PodcastIndexKeyTile].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/key_form.dart';

import '../library/podcast_index_key.dart';
import '../providers/services.dart';
import '../providers/state.dart';

const _title = 'Podcast Index key';

/// Whether a Podcast Index key is set; a tap opens the form to enter,
/// change or remove it. The key is the user's own: it is not in the app.
class PodcastIndexKeyTile extends ConsumerWidget {
  const PodcastIndexKeyTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => KeyTile(
    form: () => podcastIndexKeyForm(ref.read(podcastIndexKeyProvider)),
    status: ref.watch(podcastIndexCredentialsProvider) == null
        ? 'Not set: search uses Apple only, no Trending'
        : 'Set: search uses Podcast Index and Apple',
    title: _title,
  );
}

/// The form: the key and the secret (hidden), saved encrypted on the device.
KeyDialog podcastIndexKeyForm(PodcastIndexKeyStore store) {
  final credentials = store.credentials;
  return KeyDialog(
    fields: [
      KeyField(
        hidden: false,
        label: 'API key',
        value: credentials?.apiKey.value,
      ),
      KeyField(label: 'API secret', value: credentials?.apiSecret.value),
    ],
    help:
        'Get a free key and secret at api.podcastindex.org/signup. '
        'They stay on this phone, encrypted.',
    onRemove: credentials == null ? null : store.clear,
    onSave: (values) => store.save(apiKey: values[0], apiSecret: values[1]),
    title: _title,
  );
}
