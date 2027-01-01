/// The animations of the tips on the places.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/tip_parts.dart';
import 'package:shared_ui/tips_page.dart';

import '../../rain/rain_forecast.dart';
import '../../saved_places.dart';
import '../hour_view.dart';
import '../place_menu.dart';
import '../places_screen.dart';
import '../texts.dart';
import '../view_skeleton.dart';
import 'small_phone.dart';
import 'tip_samples.dart';

/// A saved place moves up, then another one goes away.
class ArrangePlacesTip extends StatelessWidget {
  const ArrangePlacesTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final [home, work, holidays] = texts.samplePlaces;
    final dragged = time.progress(from: 1.7, to: 2.5);
    final swiped = time.progress(from: 4.2, to: 4.9);
    final moves = time.seconds < 3.2;
    return Stack(
      children: [
        TipRow(place: dragged, child: _saved(home)),
        if (swiped < 1)
          TipSwipedRow(
            place: 1 + dragged,
            swiped: swiped,
            child: _saved(work),
          ),
        TipRow(
          lifted: time.isBetween(from: 1.5, to: 2.8),
          place: 2 - 2 * dragged,
          child: _saved(holidays),
        ),
        TipBar(child: AppBar(automaticallyImplyLeading: false, title: Text(texts.savedPlaces))),
        TipFinger(
          at: moves ? Offset(230, TipRow.middleOf(2 - 2 * dragged)) : Offset(80 + 240 * swiped, TipRow.middleOf(2)),
          down: moves ? time.visible(from: 0.5, to: 3) : time.visible(from: 3.6, to: 5),
          hold: time.hold(from: 0.8),
        ),
      ],
    );
  }

  Widget _saved(SavedPlace saved) {
    return SavedPlaceTile(onRename: () {}, saved: saved);
  }
}

/// A tap on the name of the place opens the menu, and a tap chooses a place.
class ChoosePlaceTip extends StatelessWidget {
  const ChoosePlaceTip(
    this.time, {
    super.key,
  });

  /// The end of the tap on a place: the menu closes.
  static const _chosen = 3.5;

  static const _handle = 36.0;

  /// The lines of the menu with a town under their name.
  static const _line = 72.0;

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final places = texts.samplePlaces;
    final chosen = places.last;
    final open = time.progress(from: 1.2, to: 1.6) - time.progress(from: _chosen, to: 3.8);
    // The menu has a line for the phone, then the places, then the new one.
    final height = _handle + _line * (places.length + 1) + 56;
    final top = SmallPhone.size.height - height;
    return SmallPhone(
      over: [
        Positioned.fill(
          child: ColoredBox(color: Colors.black.withValues(alpha: 0.54 * open)),
        ),
        Positioned(
          height: height,
          left: 0,
          right: 0,
          top: top + height * (1 - open),
          child: Material(
            borderRadius: const .vertical(top: .circular(28)),
            color: ColorScheme.of(context).surfaceContainerLow,
            child: Column(
              children: [
                const SizedBox(height: _handle, child: _Handle()),
                PlaceTile(
                  icon: Icons.my_location,
                  onTap: () {},
                  selected: true,
                  subtitle: texts.wherePhoneIs,
                  title: texts.here,
                ),
                for (final saved in places)
                  PlaceTile(
                    icon: Icons.place_outlined,
                    onTap: () {},
                    selected: false,
                    subtitle: saved.town.value,
                    title: saved.name.value,
                  ),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: Text(texts.addPlace),
                ),
              ],
            ),
          ),
        ),
        TipFinger(
          at: time.seconds < 1.8 ? const Offset(60, 86) : Offset(180, top + _handle + _line * 3.5),
          down: time.visible(from: 0.5, to: 1.3) + time.visible(from: 2.8, to: 3.6),
        ),
      ],
      children: [
        SmallPage(
          child: switch (time.seconds) {
            < _chosen => HourView(
              forecast: sampleRain(
                levels: const [
                  .moderate, .moderate, .heavy, .moderate, .light, .light, //
                  .light, .dry, .dry, .dry, .dry, .dry,
                ],
                updated: sampleNow,
              ),
              now: sampleNow,
              place: sampleTown,
              sunIsUp: true,
            ),
            < 4.4 => const ViewSkeleton(shape: .bars),
            _ => HourView(
              forecast: sampleRain(levels: List.filled(12, RainLevel.dry), updated: sampleNow),
              now: sampleNow,
              place: chosen.name.value,
              sunIsUp: true,
            ),
          },
        ),
      ],
    );
  }
}

/// The handle at the top of a menu.
class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: .circular(2),
          color: ColorScheme.of(context).onSurfaceVariant,
        ),
        height: 4,
        width: 32,
      ),
    );
  }
}
