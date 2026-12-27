import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/key_page.dart';

import '../api_key.dart';
import '../key_source.dart';
import '../providers.dart';
import 'texts.dart';

/// The keys of the sources: what each one gives, how to get it, and its field.
class KeysScreen extends ConsumerWidget {
  const KeysScreen({super.key, this.target});

  /// The source whose title blinks: see [KeyPage.target].
  final KeySource? target;

  static Route<void> route({KeySource? target}) =>
      MaterialPageRoute(builder: (_) => KeysScreen(target: target));

  @override
  Widget build(BuildContext context, WidgetRef ref) => KeyPage(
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
    text: context.texts.keysExplanation,
    title: context.texts.apiKeys,
  );
}

KeySection _portal(
  PortalKey? key,
  MeteokTexts texts, {
  required ApiKeyStore<PortalKey> store,
}) => KeySection(
  fields: [
    KeyField(
      allowed: ApiKey.characters,
      label: texts.portalKey,
      value: key?.value,
    ),
  ],
  gifts: [
    KeyGift(
      icon: Icons.map_outlined,
      text: texts.portalGiftRainText,
      title: texts.portalGiftRain,
    ),
    KeyGift(
      icon: Icons.map_outlined,
      text: texts.portalGiftTemperatureText,
      title: texts.portalGiftTemperature,
    ),
    KeyGift(
      icon: Icons.thermostat,
      text: texts.portalGiftNowText,
      title: texts.portalGiftNow,
    ),
  ],
  loss: texts.portalLoss,
  onRemove: key == null ? null : store.remove,
  onSave: (values) => store.save(values.single),
  service: KeySource.portal.label,
  steps: [
    KeyStep(texts.portalStepAccount, text: 'portail-api.meteofrance.fr'),
    KeyStep(texts.portalStepSubscribe),
    KeyStep(texts.portalStepKey, text: texts.portalStepKeyText),
  ],
  text: texts.portalText,
  website: Uri.https('portail-api.meteofrance.fr'),
);

KeySection _rainbow(
  RainbowKey? key,
  MeteokTexts texts, {
  required ApiKeyStore<RainbowKey> store,
}) => KeySection(
  fields: [
    KeyField(
      allowed: ApiKey.characters,
      label: texts.rainbowKey,
      value: key?.value,
    ),
  ],
  gifts: [
    KeyGift(
      icon: Icons.bar_chart,
      text: texts.rainbowGiftGraphsText,
      title: texts.rainbowGiftGraphs,
    ),
    KeyGift(
      icon: Icons.map_outlined,
      text: texts.rainbowGiftMapText,
      title: texts.rainbowGiftMap,
    ),
    KeyGift(
      icon: Icons.thermostat,
      text: texts.rainbowGiftTemperatureText,
      title: texts.rainbowGiftTemperature,
    ),
  ],
  loss: texts.rainbowLoss,
  onRemove: key == null ? null : store.remove,
  onSave: (values) => store.save(values.single),
  service: KeySource.rainbow.label,
  steps: [
    KeyStep(texts.rainbowStepAccount, text: 'developer.rainbow.ai'),
    KeyStep(texts.rainbowStepPlan, text: texts.rainbowStepPlanText),
    KeyStep(texts.rainbowStepKey, text: texts.rainbowStepKeyText),
  ],
  text: texts.rainbowText,
  website: Uri.https('developer.rainbow.ai'),
);
