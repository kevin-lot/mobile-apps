/// The parts of the animations of the tips: see `tips_page.dart`.
library;

import 'package:material_ui/material_ui.dart';

import 'ordered_list.dart';
import 'spinning_refresh.dart';
import 'swipe_to_remove.dart';
import 'tips_page.dart';

/// The bar at the top of the small phone.
class TipBar extends StatelessWidget {
  const TipBar({
    super.key,
    required this.child,
  });

  static const double height = kToolbarHeight;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      height: height,
      left: 0,
      right: 0,
      top: 0,
      child: child,
    );
  }
}

/// The logo of a refresh, under the [TipBar]: it comes down with the pull, then
/// turns.
class TipRefresh extends StatelessWidget {
  const TipRefresh({
    super.key,
    required this.mark,
    required this.pulled,
    required this.shown,
    required this.turns,
    this.color,
    this.width = 360,
  });

  /// See [SpinningMark.color].
  final Color? color;
  final Widget mark;

  /// From 0, behind the bar, to 1, at its place.
  final double pulled;

  /// From 0, gone, to 1.
  final double shown;

  final double turns;

  /// The one of the phone.
  final double width;

  @override
  Widget build(BuildContext context) {
    const size = SpinningMark.size;
    return Positioned(
      left: (width - size) / 2,
      top: TipBar.height - size + (SpinningRefresh.restsAt + size) * pulled,
      child: Opacity(
        opacity: shown,
        child: SpinningMark(
          color: color,
          mark: mark,
          turns: AlwaysStoppedAnimation(turns),
        ),
      ),
    );
  }
}

/// A row of a list, under the [TipBar].
class TipRow extends StatelessWidget {
  const TipRow({
    super.key,
    required this.child,
    required this.place,
    this.lifted = false,
  });

  static const height = 72.0;

  final Widget child;
  final bool lifted;

  /// Also between two places.
  final double place;

  static double middleOf(double place) {
    return TipBar.height + height * (place + 0.5);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      height: height,
      left: 0,
      right: 0,
      top: TipBar.height + height * place,
      child: LiftedRow(lift: lifted ? 1 : 0, child: child),
    );
  }
}

/// One animation of [TipScenes], from its own time 0.
@immutable
class TipScene {
  const TipScene({
    required this.builder,
    required this.seconds,
  });

  final Widget Function(TipTime time) builder;

  /// How long it is on the screen.
  final double seconds;
}

/// The [scenes] one after the other, with a fade between them.
class TipScenes extends StatelessWidget {
  const TipScenes(
    this.time, {
    super.key,
    required this.scenes,
  });

  final List<TipScene> scenes;
  final TipTime time;

  @override
  Widget build(BuildContext context) {
    var start = 0.0;
    for (final TipScene(:builder, :seconds) in scenes) {
      final end = start + seconds;
      if (time.isBetween(from: start, to: end)) {
        return Opacity(
          opacity: time.visible(from: start, to: end),
          child: builder(TipTime(time.seconds - start)),
        );
      }
      start = end;
    }
    return const SizedBox.shrink();
  }
}

/// A row that the finger swipes: from -1, gone to the left, to 1, to the right.
class TipSwipedRow extends StatelessWidget {
  const TipSwipedRow({
    super.key,
    required this.child,
    required this.place,
    required this.swiped,
  });

  final Widget child;
  final double place;
  final double swiped;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      height: TipRow.height,
      left: 0,
      right: 0,
      top: TipBar.height + TipRow.height * place,
      child: Stack(
        fit: .expand,
        children: [
          if (swiped != 0) RemoveBackground(alignment: swiped < 0 ? .centerRight : .centerLeft),
          FractionalTranslation(
            translation: Offset(swiped, 0),
            child: Material(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
