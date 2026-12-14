/// The settings: the keys, and the sources of the data.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_flavor.dart';
import 'package:shared_ui/key_form.dart';
import 'package:shared_ui/settings.dart';

import '../api_key.dart';
import '../providers.dart';
import 'key_forms.dart';

/// The keys and the sources. The logo of the rain screen opens it.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SettingsScreen());

  @override
  Widget build(BuildContext context) => SettingsPage(
    app: appTitle('Meteok'),
    children: [
      const SettingsSection('Online'),
      _KeyTile(
        form: rainbowKeyForm,
        store: rainbowKeyStoreProvider,
        title: rainbowKeyTitle,
        value: rainbowKeyProvider,
        without: 'no rain forecast',
      ),
      _KeyTile(
        form: portalKeyForm,
        store: portalKeyStoreProvider,
        title: portalKeyTitle,
        value: portalKeyProvider,
        without: 'no rain on the maps of +24 h and +48 h',
      ),
      // Rainbow and the Licence Ouverte ask for the source. Plan IGN may use
      // OpenStreetMap out of France: IGN does not tell.
      const SourcesTile([
        'Powered by Rainbow.ai, rainbow.ai',
        'Maps of +24 h and +48 h: Météo-France, meteofrance.fr',
        'Names of the places: geo.api.gouv.fr',
        'Map: Plan IGN, cartes.gouv.fr',
        '© OpenStreetMap contributors, openstreetmap.org/copyright',
      ]),
    ],
  );
}

class _KeyTile extends ConsumerWidget {
  const _KeyTile({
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
