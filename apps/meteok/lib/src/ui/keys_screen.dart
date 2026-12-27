import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/key_page.dart';

import '../api_key.dart';
import '../key_source.dart';
import '../providers.dart';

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
        store: ref.watch(rainbowKeyStoreProvider),
      ),
      _portal(
        ref.watch(portalKeyProvider),
        store: ref.watch(portalKeyStoreProvider),
      ),
    ],
    target: target?.label,
    text:
        'Meteok reads the weather with your own free keys. They stay on this '
        'phone, encrypted.',
    title: 'API keys',
  );
}

KeySection _portal(PortalKey? key, {required ApiKeyStore<PortalKey> store}) =>
    KeySection(
      fields: [
        KeyField(
          allowed: ApiKey.characters,
          label: 'Météo-France key',
          value: key?.value,
        ),
      ],
      gifts: const [
        KeyGift(
          icon: Icons.map_outlined,
          text: '+24 h and +48 h, from AROME',
          title: 'Rain maps',
        ),
        KeyGift(
          icon: Icons.map_outlined,
          text: 'Now from AROME-PI, +24 h and +48 h from AROME',
          title: 'Temperature maps',
        ),
        KeyGift(
          icon: Icons.thermostat,
          text: 'Each 15 minutes for one hour, from AROME-PI',
          title: 'Temperature now',
        ),
      ],
      loss:
          'Meteok shows no rain on the maps of +24 h and +48 h, no temperature '
          'now and no temperature map, until you enter a key again.',
      onRemove: key == null ? null : store.remove,
      onSave: (values) => store.save(values.single),
      service: KeySource.portal.label,
      steps: const [
        KeyStep('Make an account', text: 'portail-api.meteofrance.fr'),
        KeyStep('Subscribe to AROME and AROME-PI'),
        KeyStep(
          'Make one key, and paste it here',
          text: 'After the two subscriptions, so that it opens both',
        ),
      ],
      text:
          'One key for two forecasts: AROME for the next two days, AROME-PI '
          'for the next hour.',
      website: Uri.https('portail-api.meteofrance.fr'),
    );

KeySection _rainbow(
  RainbowKey? key, {
  required ApiKeyStore<RainbowKey> store,
}) => KeySection(
  fields: [
    KeyField(
      allowed: ApiKey.characters,
      label: 'Rainbow key',
      value: key?.value,
    ),
  ],
  gifts: const [
    KeyGift(
      icon: Icons.bar_chart,
      text: 'The next hour, +24 h and +48 h',
      title: 'Rain graphs',
    ),
    KeyGift(
      icon: Icons.map_outlined,
      text: '30 minutes before and after now',
      title: 'Rain map of now',
    ),
    KeyGift(
      icon: Icons.thermostat,
      text: '+24 h and +48 h, each hour',
      title: 'Temperature graphs',
    ),
  ],
  loss: 'Meteok shows no forecast until you enter a key again.',
  onRemove: key == null ? null : store.remove,
  onSave: (values) => store.save(values.single),
  service: KeySource.rainbow.label,
  steps: const [
    KeyStep('Make an account, with no bank card', text: 'developer.rainbow.ai'),
    KeyStep('Start the free plan', text: 'In Subscriptions'),
    KeyStep(
      'Copy the primary key, and paste it here',
      text: 'In API Keys, when the plan is active',
    ),
  ],
  text: 'The main source. Without this key, there is no forecast.',
  website: Uri.https('developer.rainbow.ai'),
);
