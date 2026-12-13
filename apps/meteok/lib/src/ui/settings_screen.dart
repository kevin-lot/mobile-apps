/// The settings: the keys, and the sources of the data.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_flavor.dart';
import 'package:shared_ui/settings.dart';

import '../api_key.dart';
import '../providers.dart';

/// The title of the form and of the tile of the key of Météo-France.
const portalKeyTitle = 'Météo-France API key';

/// The title of the form and of the tile of the key of Rainbow.
const rainbowKeyTitle = 'Rainbow API key';

/// The form of the key: hidden, saved on the device.
class KeyDialog extends StatefulWidget {
  const KeyDialog({
    super.key,
    required this.help,
    required this.store,
    required this.title,
  });

  /// Where the user gets the key.
  final String help;

  final ApiKeyStore store;

  final String title;

  @override
  State<KeyDialog> createState() => _KeyDialogState();
}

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
        help:
            'Get a free key at developer.rainbow.ai, with no bank card. It '
            'stays on this device.',
        store: rainbowKeyStoreProvider,
        title: rainbowKeyTitle,
        value: rainbowKeyProvider,
        without: 'no rain forecast',
      ),
      _KeyTile(
        help:
            'Get a free key at portail-api.meteofrance.fr. Subscribe to AROME '
            'first, then make the key. It stays on this device.',
        store: portalKeyStoreProvider,
        title: portalKeyTitle,
        value: portalKeyProvider,
        without: 'no rain on the maps of +24 h and +48 h',
      ),
      // Rainbow and the Licence Ouverte ask for the source. Plan IGN may use
      // OpenStreetMap out of France: IGN does not tell.
      const ListTile(
        leading: Icon(Icons.info_outline),
        subtitle: Text(
          'Powered by Rainbow.ai, rainbow.ai\n'
          'Maps of +24 h and +48 h: Météo-France, meteofrance.fr\n'
          'Names of the places: geo.api.gouv.fr\n'
          'Map: Plan IGN, cartes.gouv.fr\n'
          '© OpenStreetMap contributors, openstreetmap.org/copyright',
        ),
        title: Text('Sources'),
      ),
    ],
  );
}

class _KeyDialogState extends State<KeyDialog> {
  late final _value = TextEditingController(text: widget.store.key?.value);

  var _shown = false;

  @override
  Widget build(BuildContext context) => AlertDialog(
    actions: [
      if (widget.store.key != null)
        TextButton(onPressed: _remove, child: const Text('Remove')),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _value.text.trim().isEmpty ? null : _save,
        child: const Text('Save'),
      ),
    ],
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(widget.help),
          const SizedBox(height: 16),
          TextField(
            autocorrect: false,
            controller: _value,
            decoration: InputDecoration(
              labelText: 'Key',
              suffixIcon: IconButton(
                icon: Icon(_shown ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _shown = !_shown),
                tooltip: _shown ? 'Hide the key' : 'Show the key',
              ),
            ),
            enableSuggestions: false,
            inputFormatters: [
              FilteringTextInputFormatter.allow(ApiKey.characters),
            ],
            obscureText: !_shown,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    ),
    title: Text(widget.title),
  );

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    await widget.store.remove();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    await widget.store.save(_value.text);
    if (mounted) Navigator.of(context).pop();
  }
}

class _KeyTile extends ConsumerWidget {
  const _KeyTile({
    required this.help,
    required this.store,
    required this.title,
    required this.value,
    required this.without,
  });

  final String help;

  final Provider<ApiKeyStore> store;

  final String title;

  final Provider<ApiKey?> value;

  /// What is missing without the key.
  final String without;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.key),
    onTap: () => unawaited(
      showDialog<void>(
        builder: (_) =>
            KeyDialog(help: help, store: ref.read(store), title: title),
        context: context,
      ),
    ),
    subtitle: Text(ref.watch(value) == null ? 'Not set: $without' : 'Set'),
    title: Text(title),
  );
}
