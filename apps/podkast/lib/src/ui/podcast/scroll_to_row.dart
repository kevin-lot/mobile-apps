/// Scrolls the page of a podcast to one episode: see [ScrollToRow].
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';

/// Brings one row of a lazy list to the middle of the page, once. A far row is
/// not built yet: the way to it is a guess, corrected when the row exists.
class ScrollToRow {
  /// A guess is close, and the next one closer: more passes would change
  /// nothing.
  static const _maxPasses = 5;

  final controller = ScrollController();

  /// The key of the sliver list.
  final listKey = GlobalKey();

  /// The key of the row to show.
  final rowKey = GlobalKey();

  var _stopped = false;

  void dispose() {
    stop();
    controller.dispose();
  }

  /// Scrolls to the row, at [index] of [count], when the page of [context] is
  /// in. Does nothing when the row already shows.
  Future<void> show(
    BuildContext context, {
    required int count,
    required int index,
  }) async {
    final duration = motionDuration(context, Durations.medium4);
    await _pageIn(ModalRoute.of(context)?.animation);
    for (var pass = 0; pass < _maxPasses; pass++) {
      if (_stopped || !controller.hasClients) return;
      final position = controller.position;
      final row = rowKey.currentContext?.findRenderObject();
      if (row != null) {
        if (pass == 0 && _isVisible(row, position)) return;
        return position.ensureVisible(
          row,
          alignment: 0.5,
          curve: Curves.easeOut,
          duration: duration,
        );
      }
      final target = _guess((index + 0.5) / count, position);
      if (target == null) return;
      if (duration > Duration.zero) {
        await position.animateTo(
          target,
          curve: Curves.easeInOut,
          duration: duration,
        );
        continue;
      }
      position.jumpTo(target);
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// The user scrolls or taps: the page must not move on its own.
  void stop() {
    _stopped = true;
  }

  /// The scroll that puts the row at [fraction] of the list in the middle of
  /// the page. The length of the list is an estimate.
  double? _guess(
    double fraction,
    ScrollPosition position,
  ) {
    final list = listKey.currentContext?.findRenderObject();
    if (list is! RenderSliver) return null;
    final length = list.geometry?.scrollExtent;
    if (length == null) return null;
    final row = list.constraints.precedingScrollExtent + length * fraction;
    return math.min(
      math.max(0, row - position.viewportDimension / 2),
      position.maxScrollExtent,
    );
  }

  bool _isVisible(
    RenderObject row,
    ScrollPosition position,
  ) {
    final viewport = RenderAbstractViewport.of(row);
    final top = viewport.getOffsetToReveal(row, 0).offset;
    final bottom = viewport.getOffsetToReveal(row, 1).offset;
    return bottom <= position.pixels && position.pixels <= top;
  }

  /// Waits for the end of the transition to the page.
  Future<void> _pageIn(Animation<double>? animation) async {
    if (animation == null || !animation.isAnimating) return;
    final done = Completer<void>();
    void onStatus(AnimationStatus status) {
      if (!status.isAnimating && !done.isCompleted) done.complete();
    }

    animation.addStatusListener(onStatus);
    await done.future;
    animation.removeStatusListener(onStatus);
  }
}
