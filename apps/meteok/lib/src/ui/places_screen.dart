/// The saved places in the settings: see [PlacesScreen].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../saved_places.dart';
import 'place_search_screen.dart';

/// The saved places, in the order of the menu of the places. A tap renames a
/// place, a long press moves it.
class PlacesScreen extends ConsumerWidget {
  const PlacesScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const PlacesScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(savedPlacesStoreProvider);
    final places = ref.watch(savedPlacesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved places')),
      body: SafeArea(
        top: false,
        child: ReorderableListView(
          buildDefaultDragHandles: false,
          footer: ListTile(
            leading: const Icon(Icons.add),
            onTap: () => unawaited(_add(context, store)),
            title: const Text('Add a place'),
          ),
          header: places.isEmpty
              ? const ListTile(
                  title: Text(
                    'No saved place yet. Add a place, then choose it with '
                    'the place name at the top of each view.',
                  ),
                )
              : null,
          onReorderItem: (from, to) => unawaited(store.move(from, to)),
          children: [
            for (final (index, saved) in places.indexed)
              ReorderableDelayedDragStartListener(
                index: index,
                key: ValueKey(saved.place),
                child: ListTile(
                  leading: const Icon(Icons.place_outlined),
                  onTap: () => unawaited(_rename(context, store, saved)),
                  subtitle: saved.name.value == saved.town.value
                      ? null
                      : Text(saved.town.value),
                  title: Text(saved.name.value),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => unawaited(_remove(ref, store, saved)),
                    tooltip: 'Remove',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, SavedPlacesStore store) async {
    final town = await Navigator.of(context).push(PlaceSearchScreen.route());
    if (town == null) return;
    await store.add(SavedPlace.of(town));
  }

  Future<void> _remove(
    WidgetRef ref,
    SavedPlacesStore store,
    SavedPlace saved,
  ) async {
    // If not, the same place saved again would come back as the chosen one.
    final chosen = ref.read(chosenPlaceProvider.notifier);
    if (ref.read(chosenPlaceProvider) == saved.place) chosen.choose(null);
    await store.remove(saved);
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

/// A new name for [saved]. Its answer is the name, or null.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.saved});

  final SavedPlace saved;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.saved.name.value);

  @override
  Widget build(BuildContext context) => AlertDialog(
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: _save, child: const Text('Save')),
    ],
    content: TextField(
      autofocus: true,
      controller: _name,
      decoration: InputDecoration(
        helperText: 'Empty: ${widget.saved.town}',
        labelText: 'Name',
      ),
      onSubmitted: (_) => _save(),
      textCapitalization: TextCapitalization.sentences,
    ),
    title: const Text('Rename the place'),
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_name.text);
}
