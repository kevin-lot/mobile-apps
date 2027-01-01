/// The animations of the tips on the podcasts and their categories.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/tip_parts.dart';
import 'package:shared_ui/tips_page.dart';

import '../artwork.dart';
import '../category_heading.dart';
import '../drop_zone.dart';
import '../podcast_tile.dart';
import '../texts.dart';
import 'tip_samples.dart';

/// A podcast moves, then makes a category, then a category moves.
class PodcastsTip extends StatelessWidget {
  const PodcastsTip(
    this.time, {
    super.key,
  });

  /// The three gestures are long: they run faster than alone.
  static const _speed = 1.3;

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    return TipScenes(
      TipTime(time.seconds * _speed),
      scenes: const [
        TipScene(builder: _MovePodcast.new, seconds: 3.9),
        TipScene(builder: _NewCategory.new, seconds: 5.4),
        TipScene(builder: _MoveCategory.new, seconds: 3.9),
      ],
    );
  }
}

/// A category goes over the one above it.
class _MoveCategory extends StatelessWidget {
  const _MoveCategory(this.time);

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final podcasts = texts.samplePodcasts;
    final dragged = time.progress(from: 1.7, to: 2.7);
    final swapped = time.progress(from: 2.1, to: 2.6);
    final finger = _along(
      dragged,
      begin: Offset(60, _Section.topOf(1) + 24),
      end: Offset(60, _Section.topOf(0) + 24),
    );
    return Stack(
      children: [
        _Section(
          name: texts.sampleTech,
          top: _between(
            swapped,
            begin: _Section.topOf(0),
            end: _Section.topOf(1),
          ),
        ),
        for (var place = 0; place < 3; place++)
          _Tile(
            at: _Tile.placeOf(place.toDouble(), section: swapped),
            title: podcasts[place],
          ),
        _Section(
          name: texts.sampleHistory,
          top: _between(
            swapped,
            begin: _Section.topOf(1),
            end: _Section.topOf(0),
          ),
        ),
        for (var place = 0; place < 3; place++)
          _Tile(
            at: _Tile.placeOf(place.toDouble(), section: 1 - swapped),
            title: podcasts[place + 3],
          ),
        _Zone(
          shown: time.visible(from: 1.5, to: 3.3),
          child: const DropZone.deleteCategory(lit: false),
        ),
        if (time.isBetween(from: 1.5, to: 3.1))
          Positioned(
            left: finger.dx,
            top: finger.dy,
            child: LiftedCategoryTitle(texts.sampleHistory),
          ),
        TipFinger(
          at: finger,
          down: time.visible(from: 0.5, to: 3.3),
          hold: time.hold(from: 0.8),
        ),
      ],
    );
  }
}

/// A podcast goes to another category.
class _MovePodcast extends StatelessWidget {
  const _MovePodcast(this.time);

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final podcasts = texts.samplePodcasts;
    final dragged = time.progress(from: 1.7, to: 2.7);
    final moved = time.progress(from: 2.1, to: 2.5);
    final at = _along(
      dragged,
      begin: _Tile.placeOf(1, section: 0),
      end: _Tile.placeOf(1, section: 1),
    );
    return Stack(
      children: [
        _Section(
          name: texts.sampleTech,
          top: _Section.topOf(0),
        ),
        _Section(
          name: texts.sampleHistory,
          top: _Section.topOf(1),
        ),
        _Tile(
          at: _Tile.placeOf(0, section: 0),
          title: podcasts.first,
        ),
        _Tile(
          at: _Tile.placeOf(2 - moved, section: 0),
          title: podcasts[2],
        ),
        _Tile(
          at: _Tile.placeOf(0, section: 1),
          title: podcasts[3],
        ),
        _Tile(
          at: _Tile.placeOf(1 + moved, section: 1),
          title: podcasts[4],
        ),
        _Tile(
          at: _Tile.placeOf(2 + moved, section: 1),
          title: podcasts[5],
        ),
        _Zone(
          shown: time.visible(from: 1.5, to: 3.3),
          child: const DropZone.newCategory(lit: false),
        ),
        _Tile(
          at: at,
          lifted: time.isBetween(from: 1.5, to: 3.1),
          title: podcasts[1],
        ),
        TipFinger(
          at: at + _Tile.middle,
          down: time.visible(from: 0.5, to: 3.3),
          hold: time.hold(from: 0.8),
        ),
      ],
    );
  }
}

/// A podcast goes to the zone at the bottom, then its category gets a name.
class _NewCategory extends StatelessWidget {
  const _NewCategory(this.time);

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final podcasts = texts.samplePodcasts;
    final dragged = time.progress(from: 1.7, to: 2.7);
    final made = time.progress(from: 3.2, to: 3.7);
    final at = _along(
      dragged,
      begin: _Tile.placeOf(0, section: 0),
      end: const Offset(133, 300),
    );
    final dropped = time.seconds >= 3.1;
    // The name comes letter by letter, as the user types it.
    final name = texts.sampleTech.characters;
    final typed = (name.length * time.progress(from: 4, to: 4.8)).round();
    return Stack(
      children: [
        _Section(
          name: texts.noCategory,
          top: _between(
            made,
            begin: _Section.topOf(0),
            end: _Section.topOf(1),
          ),
        ),
        for (var place = 1; place < 5; place++)
          _Tile(
            at: _Tile.placeOf(
              place - time.progress(from: 2, to: 2.4),
              section: made,
            ),
            title: podcasts[place],
          ),
        if (dropped) ...[
          _Section(
            name: typed == 0 ? texts.newCategory : '${name.take(typed)}',
            shown: made,
            top: _Section.topOf(0),
          ),
          _Tile(
            at: _Tile.placeOf(0, section: 0),
            shown: made,
            title: podcasts.first,
          ),
        ],
        _Zone(
          shown: time.visible(from: 1.5, to: 3.3),
          child: DropZone.newCategory(lit: time.isBetween(from: 2.5, to: 3.1)),
        ),
        if (!dropped)
          _Tile(
            at: at,
            lifted: time.seconds >= 1.5,
            title: podcasts.first,
          ),
        TipFinger(
          at: at + _Tile.middle,
          down: time.visible(from: 0.5, to: 3.3),
          hold: time.hold(from: 0.8),
        ),
      ],
    );
  }
}

/// The name of a category, over its podcasts.
class _Section extends StatelessWidget {
  const _Section({
    required this.name,
    required this.top,
    this.shown = 1,
  });

  final String name;
  final double shown;
  final double top;

  /// The top of the section at [place], also between two places.
  static double topOf(double place) {
    return 4 + 154 * place;
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: CategoryHeading.padding,
      top: top + CategoryHeading.padding,
      child: Opacity(
        opacity: shown,
        child: CategoryTitle(name),
      ),
    );
  }
}

/// A podcast with no artwork: its title on its colour.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.at,
    required this.title,
    this.lifted = false,
    this.shown = 1,
  });

  static const middle = Offset(_size / 2, _size / 2);
  static const _size = 94.0;

  final Offset at;
  final bool lifted;
  final double shown;
  final String title;

  /// Its place in a row, also between two places.
  static Offset placeOf(
    double place, {
    required double section,
  }) {
    return Offset(
      CategoryHeading.padding + (_size + 12) * place,
      _Section.topOf(section) + 44,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: Opacity(
        opacity: shown,
        child: lifted
            ? LiftedArtwork(size: _size, title: title, url: null)
            : Artwork(
                fallbackTitle: title,
                size: _size,
                url: null,
              ),
      ),
    );
  }
}

/// The bottom of the screen during a drag.
class _Zone extends StatelessWidget {
  const _Zone({
    required this.child,
    required this.shown,
  });

  final Widget child;
  final double shown;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      height: bottomBarHeight,
      left: 0,
      right: 0,
      child: Opacity(opacity: shown, child: child),
    );
  }
}

Offset _along(
  double part, {
  required Offset begin,
  required Offset end,
}) {
  return begin + (end - begin) * part;
}

double _between(
  double part, {
  required double begin,
  required double end,
}) {
  return begin + (end - begin) * part;
}
