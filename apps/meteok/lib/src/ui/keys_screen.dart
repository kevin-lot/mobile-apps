import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/key_page.dart';

import '../api_key.dart';
import '../key_source.dart';
import '../providers.dart';
import 'texts.dart';

/// The keys of the sources: what each one gives, how to get it, and its field.
class KeysScreen extends ConsumerWidget {
  const KeysScreen({
    super.key,
    this.target,
  });

  /// The source whose section blinks: see [KeyPage.target].
  final KeySource? target;

  static Route<void> route({KeySource? target}) {
    return MaterialPageRoute(builder: (_) => KeysScreen(target: target));
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    return KeyPage(
      sections: [
        _rainbow(
          ref.watch(rainbowKeyProvider),
          context.texts,
          store: ref.watch(rainbowKeyStoreProvider),
        ),
        _portal(
          ref.watch(portalKeyProvider),
          context.texts,
          store: ref.watch(portalKeyStoreProvider),
        ),
      ],
      target: target?.label,
      title: context.texts.apiKeys,
    );
  }
}

KeySection _portal(
  PortalKey? key,
  MeteokTexts texts, {
  required ApiKeyStore<PortalKey> store,
}) {
  return KeySection(
    fields: [
      KeyField(
        allowed: ApiKey.characters,
        label: texts.portalKey,
      ),
    ],
    gifts: [
      texts.portalGiftRain,
      texts.portalGiftTemperature,
      texts.portalGiftNow,
    ],
    how: texts.portalHow,
    loss: texts.portalLoss,
    onRemove: key == null ? null : store.remove,
    onSave: (values) => store.save(values.single),
    service: KeySource.portal.label,
    website: Uri.https('portail-api.meteofrance.fr'),
  );
}

KeySection _rainbow(
  RainbowKey? key,
  MeteokTexts texts, {
  required ApiKeyStore<RainbowKey> store,
}) {
  return KeySection(
    fields: [
      KeyField(
        allowed: ApiKey.characters,
        label: texts.rainbowKey,
      ),
    ],
    gifts: [
      texts.rainbowGiftGraphs,
      texts.rainbowGiftMap,
      texts.rainbowGiftTemperature,
    ],
    how: texts.rainbowHow,
    loss: texts.rainbowLoss,
    onRemove: key == null ? null : store.remove,
    onSave: (values) => store.save(values.single),
    service: KeySource.rainbow.label,
    website: Uri.https('developer.rainbow.ai'),
  );
}
