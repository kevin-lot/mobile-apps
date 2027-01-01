/// The choice of the place of the forecasts: see [choosePlace].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../place.dart';
import '../providers.dart';
import '../saved_places.dart';
import 'place_search_screen.dart';
import 'texts.dart';

/// What the user picks in the menu: a [place], null for the place of the
/// phone, or a new place to [add].
extension type const _Choice._(({bool add, Place? place}) _value) {
  const _Choice({
    required bool add,
    required Place? place,
  }) : this._((add: add, place: place));

  bool get add {
    return _value.add;
  }

  Place? get place {
    return _value.place;
  }
}

/// A place of the menu. The [selected] one has a check.
class PlaceTile extends StatelessWidget {
  const PlaceTile({
    super.key,
    required this.icon,
    required this.onTap,
    required this.selected,
    required this.subtitle,
    required this.title,
  });

  final IconData icon;

  final VoidCallback onTap;

  final bool selected;

  final String? subtitle;

  final String title;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      onTap: onTap,
      selected: selected,
      subtitle: switch (subtitle) {
        final subtitle? => Text(subtitle),
        null => null,
      },
      title: Text(title),
      trailing: selected ? const Icon(Icons.check) : null,
    );
  }
}

class _PlaceMenu extends ConsumerWidget {
  const _PlaceMenu();

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final shown = ref.watch(shownPlaceProvider);
    final navigator = Navigator.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          children: [
            PlaceTile(
              icon: Icons.my_location,
              onTap: () => navigator.pop(_Choice(add: false, place: null)),
              selected: shown == null,
              subtitle: context.texts.wherePhoneIs,
              title: context.texts.here,
            ),
            for (final saved in ref.watch(savedPlacesProvider))
              PlaceTile(
                icon: Icons.place_outlined,
                onTap: () => navigator.pop(_Choice(add: false, place: saved.place)),
                selected: shown == saved,
                subtitle: saved.name.value == saved.town.value ? null : saved.town.value,
                title: saved.name.value,
              ),
            ListTile(
              leading: const Icon(Icons.add),
              onTap: () => navigator.pop(_Choice(add: true, place: null)),
              title: Text(context.texts.addPlace),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows the menu of the places: the place of the phone, the saved places,
/// and a search for a new one. A new place is saved, then chosen.
Future<void> choosePlace(BuildContext context) async {
  // The menu and the search close before their answer: the app stays.
  final container = ProviderScope.containerOf(context, listen: false);
  final navigator = Navigator.of(context);
  final choice = await showModalBottomSheet<_Choice>(
    builder: (context) => const _PlaceMenu(),
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
  );
  if (choice == null) return;
  final chosen = container.read(chosenPlaceProvider.notifier);
  if (!choice.add) {
    chosen.choose(choice.place);
    return;
  }
  final town = await navigator.push(PlaceSearchScreen.route());
  if (town == null) return;
  await container.read(savedPlacesStoreProvider).add(SavedPlace.of(town));
  chosen.choose(town.place);
}
