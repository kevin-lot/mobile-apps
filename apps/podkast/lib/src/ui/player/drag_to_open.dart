/// A drag on the compact player opens the full player: it follows the finger.
library;

import 'package:material_ui/material_ui.dart';

import '../common.dart';
import '../motion.dart';
import '../podcast_colors.dart';
import 'player_screen.dart';

/// A drag of [child] along [axis] opens the full player: up from the mini
/// player, right from the side player.
class DragToOpen extends StatefulWidget {
  const DragToOpen({
    super.key,
    required this.axis,
    required this.child,
    required this.enabled,
  });

  final Axis axis;
  final Widget child;

  /// False with nothing to play.
  final bool enabled;

  @override
  State<DragToOpen> createState() => _DragToOpenState();
}

class _DragToOpenState extends State<DragToOpen> {
  /// The part of the way past which a slow drag opens the player.
  static const _openAt = 0.4;

  /// The fling speed (logical px/s) that opens the full player.
  static const _openVelocity = 250.0;

  /// The sheet drawn above the screen while the finger moves it. Not a
  /// route: a push cancels the pointers, and so the drag.
  OverlayEntry? _preview;

  /// The sheet's position while the finger moves it, 0 closed to 1 open. The
  /// open route disposes of it, because the compact player can go first.
  AnimationController? _sheet;

  /// 1 if the player opens to the right or down, -1 if up.
  double get _opening => switch (widget.axis) {
    Axis.horizontal => 1,
    Axis.vertical => -1,
  };

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return switch (widget.axis) {
      Axis.horizontal => GestureDetector(
        onHorizontalDragCancel: enabled ? _dragCancelled : null,
        onHorizontalDragEnd: enabled ? _dragEnded : null,
        onHorizontalDragStart: enabled ? _dragStarted : null,
        onHorizontalDragUpdate: enabled ? _dragMoved : null,
        child: widget.child,
      ),
      Axis.vertical => GestureDetector(
        onVerticalDragCancel: enabled ? _dragCancelled : null,
        onVerticalDragEnd: enabled ? _dragEnded : null,
        onVerticalDragStart: enabled ? _dragStarted : null,
        onVerticalDragUpdate: enabled ? _dragMoved : null,
        child: widget.child,
      ),
    };
  }

  @override
  void didUpdateWidget(DragToOpen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nothing left to play: the drag ends, with no call to its end.
    if (!oldWidget.enabled || widget.enabled) return;
    // Not during the build: the preview and its overlay rebuild.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _dragCancelled();
    });
  }

  @override
  void dispose() {
    _removePreview();
    _sheet?.dispose();
    super.dispose();
  }

  void _dragCancelled() {
    _sheet?.value = 0;
    _removePreview();
  }

  Future<void> _dragEnded(DragEndDetails details) async {
    final sheet = _sheet;
    if (_preview == null || sheet == null) return;
    final velocity = (details.primaryVelocity ?? 0) * _opening;
    final open =
        velocity > _openVelocity ||
        velocity >= -_openVelocity && sheet.value > _openAt;
    if (open) {
      // The route goes on from this position.
      _removePreview();
      _sheet = null;
      Navigator.of(context)
          .push(PlayerScreen.route(context, controller: sheet));
      return;
    }
    await sheet.reverse();
    _removePreview();
  }

  void _dragMoved(DragUpdateDetails details) {
    final sheet = _sheet;
    if (_preview == null || sheet == null) return;
    final size = MediaQuery.sizeOf(context);
    final length = switch (widget.axis) {
      Axis.horizontal => size.width,
      Axis.vertical => size.height,
    };
    sheet.value += (details.primaryDelta ?? 0) * _opening / length;
  }

  void _dragStarted(DragStartDetails _) {
    // The last one may still go back: its end never comes now.
    _removePreview();
    final sheet = _sheet ??= _newSheet();
    sheet.value = 0;
    final preview = _preview = switch (widget.axis) {
      Axis.horizontal => slideInPreview(
        context,
        (_) => PlayerScreen(sheet: sheet),
        colors: (child) => NowPlayingColors(child: child),
        sheet: sheet,
      ),
      Axis.vertical => _slideUpPreview(sheet),
    };
    Overlay.of(context).insert(preview);
  }

  /// A sheet on the navigator's ticker: it lives as long as the route.
  AnimationController _newSheet() => switch (widget.axis) {
    Axis.horizontal => slideInController(context),
    Axis.vertical =>
      BottomSheet.createAnimationController(Navigator.of(context))
        ..duration = motionDuration(context, const Duration(milliseconds: 250))
        ..reverseDuration = motionDuration(
          context,
          const Duration(milliseconds: 200),
        ),
  };

  OverlayEntry _slideUpPreview(Animation<double> sheet) {
    final themes = sheetThemesOf(context);
    return OverlayEntry(
      builder: (_) => themes.wrap(_SheetPreview(sheet: sheet)),
    );
  }

  void _removePreview() {
    _preview?.remove();
    _preview?.dispose();
    _preview = null;
  }
}

/// The player's bottom sheet at [sheet] of its height, as its route draws
/// it.
class _SheetPreview extends StatelessWidget {
  const _SheetPreview({required this.sheet});

  final Animation<double> sheet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final barrier = theme.bottomSheetTheme.modalBarrierColor ?? Colors.black54;
    final top = MediaQuery.paddingOf(context).top;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: sheet,
        builder: (context, child) => Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: barrier.withValues(
                  alpha: barrier.a * sheetBarrierCurve.transform(sheet.value),
                ),
              ),
            ),
            Positioned.fill(
              top: top,
              child: FractionalTranslation(
                translation: Offset(0, 1 - sheet.value.clamp(0, 1)),
                child: child,
              ),
            ),
          ],
        ),
        child: BottomSheet(
          backgroundColor: theme.colorScheme.surface,
          builder: (_) => MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: NowPlayingColors(child: PlayerScreen(sheet: sheet)),
          ),
          enableDrag: false,
          onClosing: () {},
          showDragHandle: true,
        ),
      ),
    );
  }
}
