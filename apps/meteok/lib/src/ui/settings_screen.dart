/// The settings: the key of Météo-France, and the sources of the data.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/settings.dart';

import '../portal_key.dart';
import '../providers.dart';

/// The title of the form and of the tile of the key.
const keyTitle = 'Météo-France API key';

/// The form of the key: hidden, saved on the device.
class KeyDialog extends StatefulWidget {
  const KeyDialog({super.key, required this.store});

  final PortalKeyStore store;

  @override
  State<KeyDialog> createState() => _KeyDialogState();
}

/// The key and the sources. The logo of the rain screen opens it.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SettingsScreen());

  @override
  Widget build(BuildContext context) => const SettingsPage(
    app: 'Meteok',
    children: [
      SettingsSection('Online'),
      _KeyTile(),
      // The Licence Ouverte of the two asks for the source. Plan IGN may use
      // OpenStreetMap out of France: IGN does not tell.
      ListTile(
        leading: Icon(Icons.info_outline),
        subtitle: Text(
          'Rain: Météo-France, meteofrance.fr\n'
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
          const Text(
            'Get a free key at portail-api.meteofrance.fr. Subscribe to AROME '
            'and to AROME-PI first, then make the key: it opens the two. '
            'It stays on this device.',
          ),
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
              FilteringTextInputFormatter.allow(PortalKey.characters),
            ],
            obscureText: !_shown,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    ),
    title: const Text(keyTitle),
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
  const _KeyTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.key),
    onTap: () => unawaited(
      showDialog<void>(
        builder: (_) => KeyDialog(store: ref.read(portalKeyStoreProvider)),
        context: context,
      ),
    ),
    subtitle: Text(
      ref.watch(portalKeyProvider) == null
          ? 'Not set: no rain maps'
          : 'Set: the rain maps',
    ),
    title: const Text(keyTitle),
  );
}
