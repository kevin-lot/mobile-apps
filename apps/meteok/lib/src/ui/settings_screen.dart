/// The settings: the places, the keys, the display, and the sources of the
/// data.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_flavor.dart';
import 'package:shared_ui/key_form.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';

import '../api_key.dart';
import '../providers.dart';
import '../slow_loading.dart';
import 'key_forms.dart';
import 'places_screen.dart';

/// The places, the keys, the display and the sources. The logo of the rain screen opens it.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.target});

  static const portalKeyLine = ValueKey('portal-key');
  static const rainbowKeyLine = ValueKey('rainbow-key');

  /// The line that blinks: see [SettingsPage.target].
  final Key? target;

  static Route<void> route({Key? target}) =>
      MaterialPageRoute(builder: (_) => SettingsScreen(target: target));

  @override
  Widget build(BuildContext context) => SettingsPage(
    app: appTitle('Meteok'),
    target: target,
    children: [
      const SectionHeading('Places'),
      const _PlacesTile(),
      const SectionHeading('Online'),
      _KeyTile(
        form: rainbowKeyForm,
        key: rainbowKeyLine,
        store: rainbowKeyStoreProvider,
        title: rainbowKeyTitle,
        value: rainbowKeyProvider,
        without: 'no rain forecast',
      ),
      _KeyTile(
        form: portalKeyForm,
        key: portalKeyLine,
        store: portalKeyStoreProvider,
        title: portalKeyTitle,
        value: portalKeyProvider,
        without:
            'no rain on the maps of +24 h and +48 h, no temperature now, '
            'no temperature map',
      ),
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

class _KeyTile extends ConsumerWidget {
  const _KeyTile({
    super.key,
    required this.form,
    required this.store,
    required this.title,
    required this.value,
    required this.without,
  });

  final KeyDialog Function(ApiKeyStore store) form;

  final Provider<ApiKeyStore> store;

  final String title;

  final Provider<ApiKey?> value;

  /// What is missing without the key.
  final String without;

  @override
  Widget build(BuildContext context, WidgetRef ref) => KeyTile(
    form: () => form(ref.read(store)),
    status: ref.watch(value) == null ? 'Not set: $without' : 'Set',
    title: title,
  );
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
