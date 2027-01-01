/// The animation of the tip on the saved places.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/tip_parts.dart';
import 'package:shared_ui/tips_page.dart';

import '../places_screen.dart';
import '../texts.dart';
import 'tip_samples.dart';

/// A saved place moves up, then another one goes away.
class SavedPlacesTip extends StatelessWidget {
  const SavedPlacesTip(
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
        TipRow(
          place: dragged,
          child: SavedPlaceTile(onRename: _nothing, saved: home),
        ),
        if (swiped < 1)
          TipSwipedRow(
            place: 1 + dragged,
            swiped: swiped,
            child: SavedPlaceTile(onRename: _nothing, saved: work),
          ),
        TipRow(
          lifted: time.isBetween(from: 1.5, to: 2.8),
          place: 2 - 2 * dragged,
          child: SavedPlaceTile(onRename: _nothing, saved: holidays),
        ),
        TipBar(
          child: AppBar(
            automaticallyImplyLeading: false,
            title: Text(texts.savedPlaces),
          ),
        ),
        TipFinger(
          at: moves ? Offset(230, TipRow.middleOf(2 - 2 * dragged)) : Offset(80 + 240 * swiped, TipRow.middleOf(2)),
          down: moves ? time.visible(from: 0.5, to: 3) : time.visible(from: 3.6, to: 5),
          hold: time.hold(from: 0.8),
        ),
      ],
    );
  }
}

/// The rows of a tip do nothing.
void _nothing() {}
