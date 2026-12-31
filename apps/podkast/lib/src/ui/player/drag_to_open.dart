/// A drag on the compact player opens the full player: it follows the finger.
library;

import 'package:material_ui/material_ui.dart';

import '../layout.dart';
import 'player_screen.dart';
import 'player_sheet.dart';

/// A drag of [child], the compact player, opens the full player: up from the
/// mini player, right from the side player.
class DragToOpen extends StatefulWidget {
  const DragToOpen({
    super.key,
    required this.child,
    required this.enabled,
  });

  final Widget child;

  /// False with nothing to play.
  final bool enabled;

  @override
  State<DragToOpen> createState() {
    return _DragToOpenState();
  }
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

  PlayerDock get _dock {
    return PlayerDock.of(context);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return switch (_dock) {
      .bottom => GestureDetector(
        onVerticalDragCancel: enabled ? _dragCancelled : null,
        onVerticalDragEnd: enabled ? _dragEnded : null,
        onVerticalDragStart: enabled ? _dragStarted : null,
        onVerticalDragUpdate: enabled ? _dragMoved : null,
        child: widget.child,
      ),
      .side => GestureDetector(
        onHorizontalDragCancel: enabled ? _dragCancelled : null,
        onHorizontalDragEnd: enabled ? _dragEnded : null,
        onHorizontalDragStart: enabled ? _dragStarted : null,
        onHorizontalDragUpdate: enabled ? _dragMoved : null,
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
    final velocity = (details.primaryVelocity ?? 0) * _dock.opening;
    final open = velocity > _openVelocity || velocity >= -_openVelocity && sheet.value > _openAt;
    if (open) {
      // The route goes on from this position.
      _removePreview();
      _sheet = null;
      Navigator.of(context).push(
        PlayerScreen.route(
          context,
          position: sheet,
        ),
      );
      return;
    }
    await sheet.reverse();
    _removePreview();
  }

  void _dragMoved(DragUpdateDetails details) {
    final sheet = _sheet;
    if (_preview == null || sheet == null) return;
    final size = MediaQuery.sizeOf(context);
    final length = switch (_dock) {
      .bottom => size.height,
      .side => size.width,
    };
    sheet.value += (details.primaryDelta ?? 0) * _dock.opening / length;
  }

  void _dragStarted(DragStartDetails _) {
    // The last one may still go back: its end never comes now.
    _removePreview();
    final sheet = _sheet ??= PlayerSheet.positionFrom(context, _dock);
    sheet.value = 0;
    final preview = _preview = PlayerSheet(
      dock: _dock,
      screen: PlayerScreen(sheet: sheet),
    ).preview(context, sheet);
    Overlay.of(context).insert(preview);
  }

  void _removePreview() {
    _preview?.remove();
    _preview?.dispose();
    _preview = null;
  }
}
