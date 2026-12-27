/// The settings: the places, the keys, the display, and the sources of the
/// data.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';

import '../key_source.dart';
import '../providers.dart';
import '../slow_loading.dart';
import 'keys_screen.dart';
import 'places_screen.dart';

/// The logo of the first screen opens it.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SettingsScreen());

  @override
  Widget build(BuildContext context) => SettingsPage(
    app: appTitle('Meteok'),
    children: [
      const SectionHeading('Places'),
      const _PlacesTile(),
      const SectionHeading('Online'),
      const _KeysTile(),
      const SectionHeading('Display'),
      const _SlowLoadingTile(),
      // Rainbow and the Licence Ouverte ask for the source. Plan IGN may use
      // OpenStreetMap out of France: IGN does not tell.
      const SourcesSection([
        'Powered by Rainbow.ai, rainbow.ai',
        'Maps of +24 h and +48 h, temperature: Météo-France, meteofrance.fr',
        'Names of the places: geo.api.gouv.fr',
        'Map: Plan IGN, cartes.gouv.fr',
        '© OpenStreetMap contributors, openstreetmap.org/copyright',
      ]),
    ],
  );
}

/// The keys of the sources, and which ones are set. A tap opens their page.
class _KeysTile extends ConsumerWidget {
  const _KeysTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String state(KeySource source, {required bool isSet}) =>
        '${source.label}: ${isSet ? 'set' : 'not set'}';
    return ListTile(
      leading: const Icon(Icons.key),
      onTap: () => Navigator.of(context).push(KeysScreen.route()),
      subtitle: Text(
        [
          state(.rainbow, isSet: ref.watch(rainbowKeyProvider) != null),
          state(.portal, isSet: ref.watch(portalKeyProvider) != null),
        ].join(' · '),
      ),
      title: const Text('API keys'),
    );
  }
}

class _PlacesTile extends ConsumerWidget {
  const _PlacesTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(savedPlacesProvider).length;
    return ListTile(
      leading: const Icon(Icons.place_outlined),
      onTap: () => Navigator.of(context).push(PlacesScreen.route()),
      subtitle: Text(switch (count) {
        0 => 'None: the forecasts are where the phone is',
        1 => '1 place',
        _ => '$count places',
      }),
      title: const Text('Saved places'),
    );
  }
}

class _SlowLoadingTile extends ConsumerWidget {
  const _SlowLoadingTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile(
    onChanged: (on) =>
        unawaited(ref.read(slowLoadingProvider.notifier).change(on: on)),
    secondary: const Icon(Icons.slow_motion_video),
    subtitle: Text(
      'Each loading animation stays at least '
      '${SlowLoading.shortest.inSeconds} seconds',
    ),
    title: const Text('Slow loading'),
    value: ref.watch(slowLoadingProvider),
  );
}
