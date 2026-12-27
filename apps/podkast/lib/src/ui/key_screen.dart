import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/key_page.dart';

import '../providers/services.dart';
import '../providers/state.dart';

/// The Podcast Index key: what it gives, how to get it, and its fields. The
/// key is the user's own: it is not in the app.
class KeyScreen extends ConsumerWidget {
  const KeyScreen({super.key, this.isTarget = false});

  static const _service = 'Podcast Index';

  /// The key is missing or refused: see [KeyPage.target].
  final bool isTarget;

  static Route<void> route({bool isTarget = false}) =>
      MaterialPageRoute(builder: (_) => KeyScreen(isTarget: isTarget));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(podcastIndexKeyProvider);
    final credentials = ref.watch(podcastIndexCredentialsProvider);
    return KeyPage(
      sections: [
        KeySection(
          fields: [
            KeyField(
              hidden: false,
              label: 'API key',
              value: credentials?.apiKey.value,
            ),
            KeyField(label: 'API secret', value: credentials?.apiSecret.value),
          ],
          gifts: const [
            KeyGift(
              icon: Icons.search,
              text: 'Also the podcasts that Apple does not have',
              title: 'More results in the search',
            ),
            KeyGift(
              icon: Icons.trending_up,
              text: 'The podcasts that people listen to now',
              title: 'Trending',
            ),
            KeyGift(
              icon: Icons.share_outlined,
              text: 'It tells which podcasts are public',
              title: 'More podcasts to share',
            ),
          ],
          loss:
              'The search uses Apple only, and there is no Trending, until you '
              'enter a key again.',
          onRemove: credentials == null ? null : store.clear,
          onSave: (values) =>
              store.save(apiKey: values[0], apiSecret: values[1]),
          service: _service,
          steps: const [
            KeyStep('Sign up', text: 'api.podcastindex.org/signup'),
            KeyStep('Copy the key and the secret, and paste them here'),
          ],
          text:
              'An open directory of podcasts. Without this key, the search '
              'uses Apple only.',
          website: Uri.https('api.podcastindex.org', 'signup'),
        ),
      ],
      target: isTarget ? _service : null,
      text:
          'Podkast finds podcasts with your own free key. It stays on this '
          'phone, encrypted.',
      title: 'API key',
    );
  }
}
