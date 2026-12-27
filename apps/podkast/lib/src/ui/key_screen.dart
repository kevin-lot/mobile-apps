import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/key_page.dart';

import '../providers/services.dart';
import '../providers/state.dart';
import 'texts.dart';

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
              label: context.texts.apiKey,
              value: credentials?.apiKey.value,
            ),
            KeyField(
              label: context.texts.apiSecret,
              value: credentials?.apiSecret.value,
            ),
          ],
          gifts: [
            KeyGift(
              icon: Icons.search,
              text: context.texts.keyGiftResultsText,
              title: context.texts.keyGiftResults,
            ),
            KeyGift(
              icon: Icons.trending_up,
              text: context.texts.keyGiftTrendingText,
              title: context.texts.trending,
            ),
            KeyGift(
              icon: Icons.share_outlined,
              text: context.texts.keyGiftShareText,
              title: context.texts.keyGiftShare,
            ),
          ],
          loss: context.texts.keyLoss,
          onRemove: credentials == null ? null : store.clear,
          onSave: (values) =>
              store.save(apiKey: values[0], apiSecret: values[1]),
          service: _service,
          steps: [
            KeyStep(
              context.texts.keyStepSignUp,
              text: 'api.podcastindex.org/signup',
            ),
            KeyStep(context.texts.keyStepCopy),
          ],
          text: context.texts.keyText,
          website: Uri.https('api.podcastindex.org', 'signup'),
        ),
      ],
      target: isTarget ? _service : null,
      text: context.texts.keyExplanation,
      title: context.texts.apiKey,
    );
  }
}
