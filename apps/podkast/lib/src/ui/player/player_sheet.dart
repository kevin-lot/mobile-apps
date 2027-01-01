/// The sheets of the player: from the bottom or from the left, where the
/// compact player is. See [PlayerSheet].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';

import '../layout.dart';
import '../motion.dart';
import '../podcast_colors.dart';

/// [screen] in a sheet that comes from the compact player, at [dock], in the
/// colours of the podcast that plays.
class PlayerSheet {
  const PlayerSheet({
    required this.dock,
    required this.screen,
  });

  final PlayerDock dock;

  final Widget screen;

  /// Closes the sheet of [context] and all routes above it: "Up next", a menu,
  /// a dialog.
  static void close(BuildContext context) {
    final sheet = ModalRoute.of(context);
    if (sheet == null) return;
    if (sheet is! _SlideUpRoute && sheet is! _SlideInRoute) return;
    // Already closing: popUntil would not meet it and would close more.
    if (!sheet.isActive) return;
    var closed = false;
    Navigator.of(context).popUntil((route) {
      if (closed) return true;
      closed = route == sheet;
      return false;
    });
  }

  /// The position of a sheet from [dock], 0 closed to 1 open, for a finger. On
  /// the navigator's ticker: it lives as long as the route.
  static AnimationController positionFrom(
    BuildContext context,
    PlayerDock dock,
  ) {
    return switch (dock) {
      .bottom =>
        BottomSheet.createAnimationController(Navigator.of(context))
          ..duration = motionDuration(
            context,
            const Duration(milliseconds: 250),
          )
          ..reverseDuration = motionDuration(
            context,
            const Duration(milliseconds: 200),
          ),
      .side => AnimationController(
        duration: motionDuration(context, _SlideInRoute.duration),
        vsync: Navigator.of(context),
      ),
    };
  }

  /// The sheet at [position], drawn as its route draws it. For a drag: a push
  /// cancels the pointers, and so the drag.
  OverlayEntry preview(
    BuildContext context,
    Animation<double> position,
  ) {
    final themes = _themesOf(context);
    return OverlayEntry(
      builder: (_) => themes.wrap(
        _SheetPreview(
          dock: dock,
          position: position,
          screen: screen,
        ),
      ),
    );
  }

  /// The route goes on from [position] ([positionFrom]), and disposes of it.
  Route<void> route(
    BuildContext context, {
    AnimationController? position,
  }) {
    return switch (dock) {
      .bottom => _SlideUpRoute(
        // The screen's own colour, so the drag handle strip blends in.
        backgroundColor: Theme.of(context).colorScheme.surface,
        builder: (_) => _ClosesOnTurn(
          child: _PullDownToClose(
            child: NowPlayingColors(child: screen),
          ),
        ),
        capturedThemes: _themesOf(context),
        // Full width on wide windows too (sheets cap it at 640 by default).
        constraints: const BoxConstraints(),
        enableDrag: true,
        isScrollControlled: true,
        sheetAnimationStyle: animationsOff(context) ? AnimationStyle.noAnimation : _restOfTheWay(position),
        showDragHandle: true,
        transitionAnimationController: position,
        useSafeArea: true,
      ),
      .side => _SlideInRoute(
        barrierColor: _barrierColor(context),
        barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
        screen: screen,
        themes: _themesOf(context),
        transitionController: position,
        transitionDuration: motionDuration(context, _SlideInRoute.duration),
      ),
    };
  }
}

/// Closes its sheet, and all above it, when the phone turns: the sheet came
/// from the compact player, which moves to the other dock ([PlayerDock]).
class _ClosesOnTurn extends StatefulWidget {
  const _ClosesOnTurn({required this.child});

  final Widget child;

  @override
  State<_ClosesOnTurn> createState() {
    return _ClosesOnTurnState();
  }
}

class _ClosesOnTurnState extends State<_ClosesOnTurn> {
  PlayerDock? _dock;

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dock = PlayerDock.of(context);
    final turned = _dock != null && _dock != dock;
    _dock = dock;
    if (!turned) return;
    // Not during the build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) PlayerSheet.close(context);
    });
  }
}

/// Closes its route when the finger pulls a list down past its top. Without
/// it, a sheet whose content scrolls would not close with a swipe.
class _PullDownToClose extends StatefulWidget {
  const _PullDownToClose({required this.child});

  /// How far to pull past the top, in logical pixels.
  static const threshold = 80.0;

  final Widget child;

  @override
  State<_PullDownToClose> createState() {
    return _PullDownToCloseState();
  }
}

class _PullDownToCloseState extends State<_PullDownToClose> {
  var _pulled = 0.0;

  @override
  Widget build(BuildContext context) {
    return NotificationListener(
      onNotification: _onScroll,
      child: widget.child,
    );
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    switch (notification) {
      case OverscrollNotification(:final overscroll, :final dragDetails) when overscroll < 0 && dragDetails != null:
        _pulled -= overscroll;
        if (_pulled > _PullDownToClose.threshold) {
          _pulled = 0;
          Navigator.of(context).maybePop();
        }
      case ScrollEndNotification():
        _pulled = 0;
      default:
        break;
    }
    return false;
  }
}

/// The sheet of [screen] at [position], before its route.
class _SheetPreview extends StatelessWidget {
  const _SheetPreview({
    required this.dock,
    required this.position,
    required this.screen,
  });

  /// The curve of the barrier of a route ([ModalRoute.barrierCurve]).
  static const _barrierCurve = Curves.ease;

  final PlayerDock dock;
  final Animation<double> position;
  final Widget screen;

  @override
  Widget build(BuildContext context) {
    final barrier = _barrierColor(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: position,
          builder: (context, child) {
            final closed = 1 - position.value;
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: barrier.withValues(alpha: barrier.a * _barrierCurve.transform(position.value)),
                  ),
                ),
                Positioned.fill(
                  // A sheet from the bottom stays under the status bar.
                  top: switch (dock) {
                    .bottom => MediaQuery.paddingOf(context).top,
                    .side => 0,
                  },
                  child: FractionalTranslation(
                    translation: switch (dock) {
                      .bottom => Offset(0, closed),
                      .side => Offset(-closed, 0),
                    },
                    child: child,
                  ),
                ),
              ],
            );
          },
          child: switch (dock) {
            .bottom => BottomSheet(
              backgroundColor: Theme.of(context).colorScheme.surface,
              builder: (_) => MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: NowPlayingColors(child: screen),
              ),
              enableDrag: false,
              onClosing: () {},
              showDragHandle: true,
            ),
            .side => NowPlayingColors(
              child: _SideSheet(
                onClose: () {},
                child: screen,
              ),
            ),
          },
        ),
      ),
    );
  }
}

/// The sheet of [route], which follows the finger.
class _SideFrame extends StatelessWidget {
  const _SideFrame(this.route);

  final _SlideInRoute route;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return _SideSheet(
      // Only this sheet: not "Up next" or a menu above it.
      onClose: () {
        if (route.isCurrent) route.navigator?.pop();
      },
      onDragEnd: route._release,
      onDragStart: (_) => route._grab(),
      onDragUpdate: (details) => route._drag(details, width),
      child: route.screen,
    );
  }
}

/// The drag handle of a sheet from the left, on its right edge: the one of a
/// bottom sheet, turned a quarter. A tap on it closes the sheet (TalkBack).
class _SideHandle extends StatelessWidget {
  const _SideHandle({
    required this.color,
    required this.onTap,
    required this.size,
  });

  final Color color;
  final VoidCallback onTap;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      container: true,
      label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      onTap: onTap,
      child: SizedBox(
        width: kMinInteractiveDimension,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size.width / 2),
              color: color,
            ),
            child: SizedBox.fromSize(size: size),
          ),
        ),
      ),
    );
  }
}

/// A bottom sheet turned a quarter ([sheetTheme]): its corners and handle
/// on the right.
class _SideSheet extends StatelessWidget {
  const _SideSheet({
    required this.child,
    required this.onClose,
    this.onDragEnd,
    this.onDragStart,
    this.onDragUpdate,
  });

  /// Between the sheet and the right edge, as the status bar is above a
  /// bottom sheet: the screen under it shows.
  static const _edgeGap = 24.0;

  final Widget child;

  /// A tap on the handle (TalkBack).
  final VoidCallback onClose;

  final GestureDragEndCallback? onDragEnd;
  final GestureDragStartCallback? onDragStart;
  final GestureDragUpdateCallback? onDragUpdate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sheet = theme.bottomSheetTheme;
    // The top corner of a bottom sheet, on the right of this one.
    final corner = switch (sheet.shape ?? sheetTheme.shape) {
      RoundedRectangleBorder(:final BorderRadius borderRadius) => borderRadius.topLeft,
      _ => Radius.zero,
    };
    final handle = sheet.dragHandleSize ?? sheetHandleSize;
    return SafeArea(
      bottom: false,
      left: false,
      minimum: const EdgeInsets.only(right: _edgeGap),
      top: false,
      child: GestureDetector(
        onHorizontalDragEnd: onDragEnd,
        onHorizontalDragStart: onDragStart,
        onHorizontalDragUpdate: onDragUpdate,
        child: Material(
          clipBehavior: Clip.antiAlias,
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(
              right: corner,
            ),
          ),
          child: Row(
            children: [
              Expanded(child: child),
              _SideHandle(
                color: sheet.dragHandleColor ?? theme.colorScheme.onSurfaceVariant,
                onTap: onClose,
                // Turned a quarter: tall and thin.
                size: Size(handle.height, handle.width),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A sheet from the left: it follows a horizontal swipe.
class _SlideInRoute extends PageRoute<void> {
  _SlideInRoute({
    required this.barrierColor,
    required this.barrierLabel,
    required this.screen,
    required this.themes,
    required this.transitionController,
    required this.transitionDuration,
  });

  static const duration = Duration(milliseconds: 300);
  static const _curve = Easing.emphasizedDecelerate;

  /// In logical pixels per second, as for a bottom sheet.
  static const _flingVelocity = 700.0;

  static final _fromLeft = Tween(
    begin: const Offset(-1, 0),
    end: Offset.zero,
  );

  /// The page follows the finger: from the start to the end of a drag.
  var _dragging = false;

  /// Pushed part of the way open by the finger on the side player: it goes
  /// on from there, linear as after a swipe, so it does not jump.
  var _fromFinger = false;

  @override
  final Color? barrierColor;

  @override
  final String barrierLabel;

  final Widget screen;

  final CapturedThemes themes;

  /// Given by the side player, or null: the route makes its own.
  final AnimationController? transitionController;

  @override
  final Duration transitionDuration;

  @override
  bool get barrierDismissible {
    return true;
  }

  @override
  bool get maintainState {
    return true;
  }

  @override
  bool get opaque {
    return false;
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return themes.wrap(
      // Around the frame too: its handle strip has the colours of the screen.
      NowPlayingColors(
        child: _ClosesOnTurn(
          child: _SideFrame(this),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Linear under the finger, so the page does not lag behind it.
    final moves = navigator?.userGestureInProgress ?? false ? animation : animation.drive(CurveTween(curve: _curve));
    return SlideTransition(
      position: moves.drive(_fromLeft),
      child: child,
    );
  }

  @override
  AnimationController createAnimationController() {
    return transitionController ?? super.createAnimationController();
  }

  @override
  TickerFuture didPush() {
    final controller = this.controller;
    if (controller == null) return super.didPush();
    final from = controller.value;
    final pushed = super.didPush();
    // Already open (no animations): nothing left to make linear.
    if (from == 0 || !controller.isAnimating) return pushed;
    _fromFinger = true;
    navigator?.didStartUserGesture();
    void ended(AnimationStatus status) {
      if (status.isAnimating) return;
      controller.removeStatusListener(ended);
      _stopFromFinger();
    }

    controller.addStatusListener(ended);
    return pushed;
  }

  @override
  void dispose() {
    // Removed during a swipe: the end of the drag never comes.
    if (_dragging) navigator?.didStopUserGesture();
    _stopFromFinger();
    super.dispose();
  }

  void _drag(
    DragUpdateDetails details,
    double width,
  ) {
    // Closed by the app during the swipe: its exit animation goes on.
    if (!_dragging || !isCurrent) return;
    controller?.value += (details.primaryDelta ?? 0) / width;
  }

  void _grab() {
    // Already closing, or under "Up next": the swipe is not for this page.
    if (!isCurrent) return;
    final controller = this.controller;
    final navigator = this.navigator;
    if (controller == null || navigator == null) return;
    _dragging = true;
    // Where the curve put the page, so it does not jump while it opens.
    if (!navigator.userGestureInProgress) {
      controller.value = _curve.transform(controller.value);
    }
    navigator.didStartUserGesture();
  }

  void _release(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    final controller = this.controller;
    final navigator = this.navigator;
    if (controller == null || navigator == null) return;
    final velocity = details.primaryVelocity ?? 0;
    final closes = switch ((isCurrent, velocity.abs() >= _flingVelocity)) {
      // Closed by the app, or covered by a new route, during the swipe.
      (false, _) => !isActive,
      (true, true) => velocity < 0,
      (true, false) => controller.value < 0.5,
    };
    if (closes && isCurrent) navigator.pop();
    if (!closes) controller.forward();
    if (!controller.isAnimating) {
      navigator.didStopUserGesture();
      return;
    }
    // Linear to the end too: a curve from here would make the page jump.
    void ended(AnimationStatus status) {
      if (status.isAnimating) return;
      controller.removeStatusListener(ended);
      navigator.didStopUserGesture();
    }

    controller.addStatusListener(ended);
  }

  void _stopFromFinger() {
    if (!_fromFinger) return;
    _fromFinger = false;
    navigator?.didStopUserGesture();
  }
}

/// A sheet that disposes the controller it is given.
class _SlideUpRoute extends ModalBottomSheetRoute<void> {
  _SlideUpRoute({
    required super.builder,
    required super.isScrollControlled,
    super.backgroundColor,
    super.capturedThemes,
    super.constraints,
    super.enableDrag,
    super.sheetAnimationStyle,
    super.showDragHandle,
    super.transitionAnimationController,
    super.useSafeArea,
  });

  @override
  void dispose() {
    super.dispose();
    transitionAnimationController?.dispose();
  }
}

/// The default of a bottom sheet route.
Color _barrierColor(BuildContext context) {
  return Theme.of(context).bottomSheetTheme.modalBarrierColor ?? Colors.black54;
}

/// The curve of the bottom sheet from where the finger let it go: the sheet
/// does not jump. Null: the default.
AnimationStyle? _restOfTheWay(AnimationController? controller) {
  final from = controller?.value ?? 0;
  if (from == 0) return null;
  // As a bottom sheet after a drag on it ([BottomSheet]).
  return AnimationStyle(
    curve: Split(
      from,
      endCurve: Easing.legacyDecelerate,
    ),
  );
}

/// The colours of the caller, as a bottom sheet keeps them.
CapturedThemes _themesOf(BuildContext context) {
  return InheritedTheme.capture(
    from: context,
    to: Navigator.of(context).context,
  );
}
