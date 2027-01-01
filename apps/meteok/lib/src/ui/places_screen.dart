/// The saved places in the settings: see [PlacesScreen].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/ordered_list.dart';
import 'package:shared_ui/texts.dart';

import '../providers.dart';
import '../saved_places.dart';
import 'texts.dart';

/// The saved places, in the order of the menu of the places. Only this menu
/// adds one: see `choosePlace`.
class PlacesScreen extends ConsumerWidget {
  const PlacesScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const PlacesScreen());
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final store = ref.watch(savedPlacesStoreProvider);
    final places = ref.watch(savedPlacesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.texts.savedPlaces)),
      body: SafeArea(
        top: false,
        child: OrderedList(
          header: places.isEmpty ? ListTile(title: Text(context.texts.noSavedPlace)) : null,
          items: places,
          keyOf: (saved) => ValueKey(saved.place),
          onMove: (from, to) => unawaited(store.move(from: from, to: to)),
          onRemove: store.remove,
          removeLabel: context.sharedTexts.remove,
          rowBuilder: (saved, _) => SavedPlaceTile(
            onRename: () => unawaited(_rename(context, store, saved)),
            saved: saved,
          ),
        ),
      ),
    );
  }

  Future<void> _rename(
    BuildContext context,
    SavedPlacesStore store,
    SavedPlace saved,
  ) async {
    final name = await showDialog<String>(
      builder: (context) => _RenameDialog(saved: saved),
      context: context,
    );
    if (name == null) return;
    await store.rename(saved, PlaceName.tryParse(name));
  }
}

/// The name and the town of [saved], and the button of a new name.
class SavedPlaceTile extends StatelessWidget {
  const SavedPlaceTile({
    super.key,
    required this.onRename,
    required this.saved,
  });

  final VoidCallback onRename;

  final SavedPlace saved;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.place_outlined),
      subtitle: saved.name.value == saved.town.value ? null : Text(saved.town.value),
      title: Text(saved.name.value),
      trailing: IconButton(
        icon: const Icon(Icons.edit_outlined),
        onPressed: onRename,
        tooltip: context.texts.renamePlace,
      ),
    );
  }
}

/// A new name for [saved]. Its answer is the name, or null.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.saved});

  final SavedPlace saved;

  @override
  State<_RenameDialog> createState() {
    return _RenameDialogState();
  }
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.saved.name.value);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.sharedTexts.cancel),
        ),
        TextButton(
          onPressed: _save,
          child: Text(context.sharedTexts.save),
        ),
      ],
      content: TextField(
        autofocus: true,
        controller: _name,
        decoration: InputDecoration(
          helperText: context.texts.emptyName(town: '${widget.saved.town}'),
          labelText: context.texts.placeName,
        ),
        onSubmitted: (_) => _save(),
        textCapitalization: TextCapitalization.sentences,
      ),
      title: Text(context.texts.renamePlace),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(_name.text);
  }
}
