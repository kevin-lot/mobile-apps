import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';

import 'layout.dart';
import 'motion.dart';

/// The curve of the barrier of a route ([ModalRoute.barrierCurve]), for the
/// previews of the sheets.
const sheetBarrierCurve = Curves.ease;

/// A screen title with a muted count after it: "Podcasts  12".
class CountedTitle extends StatelessWidget {
  const CountedTitle({
    super.key,
    required this.count,
    required this.title,
    this.style,
    this.tooltip,
  });

  /// Hidden while unknown (e.g. before the first scan).
  final int? count;

  final TextStyle? style;
  final String title;

  /// Says what [count] counts.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final row = Row(
      mainAxisSize: .min,
      children: [
        // A long title (a folder path) shortens; the count stays visible.
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Text(
            '$count',
            style: style?.copyWith(color: muted, fontWeight: FontWeight.normal),
          ),
        ],
      ],
    );
    final tooltip = this.tooltip;
    if (tooltip == null || count == null) return row;
    return Tooltip(message: tooltip, child: row);
  }
}

/// The line between rows of episode lists.
class ListDivider extends StatelessWidget {
  const ListDivider({super.key});

  @override
  Widget build(BuildContext context) => const Divider(height: 1);
}

/// Closes its route when the finger pulls a list down past its top. Without
/// it, a sheet whose content scrolls would not close with a swipe.
class PullDownToClose extends StatefulWidget {
  const PullDownToClose({super.key, required this.child});

  /// How far to pull past the top, in logical pixels.
  static const threshold = 80.0;

  final Widget child;

  @override
  State<PullDownToClose> createState() => _PullDownToCloseState();
}

/// Closes its sheet, and all above it, when the phone turns: the sheet came
/// from the compact player, which moves to the other dock ([PlayerDock]).
class _ClosesOnTurn extends StatefulWidget {
  const _ClosesOnTurn({required this.child});

  final Widget child;

  @override
  State<_ClosesOnTurn> createState() => _ClosesOnTurnState();
}

class _ClosesOnTurnState extends State<_ClosesOnTurn> {
  PlayerDock? _dock;

  @override
  Widget build(BuildContext context) => widget.child;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dock = PlayerDock.of(context);
    final turned = _dock != null && _dock != dock;
    _dock = dock;
    if (!turned) return;
    // Not during the build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) closeSlideUps(context);
    });
  }
}

class _PullDownToCloseState extends State<PullDownToClose> {
  var _pulled = 0.0;

  @override
  Widget build(BuildContext context) =>
      NotificationListener(onNotification: _onScroll, child: widget.child);

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    switch (notification) {
      case OverscrollNotification(:final overscroll, :final dragDetails)
          when overscroll < 0 && dragDetails != null:
        _pulled -= overscroll;
        if (_pulled > PullDownToClose.threshold) {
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
  Widget build(BuildContext context) => Semantics(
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
      RoundedRectangleBorder(:final BorderRadius borderRadius) =>
        borderRadius.topLeft,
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
            borderRadius: BorderRadius.horizontal(right: corner),
          ),
          child: Row(
            children: [
              Expanded(child: child),
              _SideHandle(
                color:
                    sheet.dragHandleColor ?? theme.colorScheme.onSurfaceVariant,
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

/// A sheet from the left (see [slideInRoute]): it follows a horizontal
/// swipe.
class _SlideInRoute extends PageRoute<void> {
  _SlideInRoute({
    required this.barrierColor,
    required this.barrierLabel,
    required this.builder,
    required this.colors,
    required this.themes,
    required this.transitionController,
    required this.transitionDuration,
  });

  static const duration = Duration(milliseconds: 300);
  static const _curve = Easing.emphasizedDecelerate;

  /// In logical pixels per second, as for a bottom sheet.
  static const _flingVelocity = 700.0;

  static final _fromLeft = Tween(begin: const Offset(-1, 0), end: Offset.zero);

  /// The page follows the finger: from the start to the end of a drag.
  var _dragging = false;

  /// Pushed part of the way open by the finger on the side player: it goes
  /// on from there, linear as after a swipe, so it does not jump.
  var _fromFinger = false;

  @override
  final Color? barrierColor;

  @override
  final String barrierLabel;

  final WidgetBuilder builder;

  /// Around the frame too: its handle strip has the colours of the screen.
  final Widget Function(Widget child)? colors;

  final CapturedThemes themes;

  /// Given by the side player, or null: the route makes its own.
  final AnimationController? transitionController;

  @override
  final Duration transitionDuration;

  @override
  bool get barrierDismissible => true;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => false;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final frame = _ClosesOnTurn(child: Builder(builder: _frame));
    return themes.wrap(colors?.call(frame) ?? frame);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Linear under the finger, so the page does not lag behind it.
    final moves = navigator?.userGestureInProgress ?? false
        ? animation
        : animation.drive(CurveTween(curve: _curve));
    return SlideTransition(position: moves.drive(_fromLeft), child: child);
  }

  @override
  AnimationController createAnimationController() =>
      transitionController ?? super.createAnimationController();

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

  void _drag(DragUpdateDetails details, double width) {
    // Closed by the app during the swipe: its exit animation goes on.
    if (!_dragging || !isCurrent) return;
    controller?.value += (details.primaryDelta ?? 0) / width;
  }

  Widget _frame(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return _SideSheet(
      // Only this sheet: not "Up next" or a menu above it.
      onClose: () {
        if (isCurrent) navigator?.pop();
      },
      onDragEnd: _release,
      onDragStart: (_) => _grab(),
      onDragUpdate: (details) => _drag(details, width),
      child: builder(context),
    );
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

/// A sheet that disposes the controller it is given (see [slideUpRoute]).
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

/// Closes the sheet or the slide-in page of [context] and all routes above
/// it: "Up next", a menu, a dialog.
void closeSlideUps(BuildContext context) {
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

/// The position of a sheet from the left: 0 closed, 1 open. A finger drags it
/// out of the side player: see [slideInPreview].
AnimationController slideInController(BuildContext context) =>
    AnimationController(
      duration: motionDuration(context, _SlideInRoute.duration),
      vsync: Navigator.of(context),
    );

/// The sheet of [slideInRoute] at [sheet], before its route: a push would
/// cancel the pointers, and so the drag.
OverlayEntry slideInPreview(
  BuildContext context,
  WidgetBuilder builder, {
  required Animation<double> sheet,
  Widget Function(Widget child)? colors,
}) {
  final barrier = _barrierColor(context);
  final themes = sheetThemesOf(context);
  final frame = Builder(
    builder: (context) => _SideSheet(onClose: () {}, child: builder(context)),
  );
  return OverlayEntry(
    builder: (_) => ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: sheet,
          builder: (context, child) {
            final open = sheet.value.clamp(0.0, 1.0);
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: barrier.withValues(
                      alpha: barrier.a * sheetBarrierCurve.transform(open),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: FractionalTranslation(
                    translation: Offset(open - 1, 0),
                    child: child,
                  ),
                ),
              ],
            );
          },
          child: themes.wrap(colors?.call(frame) ?? frame),
        ),
      ),
    ),
  );
}

/// A sheet from the left edge, where the side player is (landscape). The
/// route disposes of [controller] ([slideInController]).
Route<void> slideInRoute(
  BuildContext context,
  WidgetBuilder builder, {
  Widget Function(Widget child)? colors,
  AnimationController? controller,
}) => _SlideInRoute(
  barrierColor: _barrierColor(context),
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  builder: builder,
  colors: colors,
  themes: sheetThemesOf(context),
  transitionController: controller,
  transitionDuration: motionDuration(context, _SlideInRoute.duration),
);

/// Opens a screen as a full-height sheet that slides up. The route disposes
/// of [controller], with which the mini player moves it.
Route<void> slideUpRoute(
  BuildContext context,
  WidgetBuilder builder, {
  AnimationController? controller,
}) => _SlideUpRoute(
  // The screen's own colour, so the drag handle strip blends in.
  backgroundColor: Theme.of(context).colorScheme.surface,
  builder: (context) =>
      _ClosesOnTurn(child: PullDownToClose(child: builder(context))),
  capturedThemes: sheetThemesOf(context),
  // Full width on wide windows too (sheets cap it at 640 by default).
  constraints: const BoxConstraints(),
  enableDrag: true,
  isScrollControlled: true,
  sheetAnimationStyle: animationsOff(context)
      ? AnimationStyle.noAnimation
      : _restOfTheWay(controller),
  showDragHandle: true,
  transitionAnimationController: controller,
  useSafeArea: true,
);

/// The default of a bottom sheet route, as for [slideUpRoute].
Color _barrierColor(BuildContext context) =>
    Theme.of(context).bottomSheetTheme.modalBarrierColor ?? Colors.black54;

/// The curve of the bottom sheet from where the finger let it go: the sheet
/// does not jump. Null: the default.
AnimationStyle? _restOfTheWay(AnimationController? controller) {
  final from = controller?.value ?? 0;
  if (from == 0) return null;
  // As a bottom sheet after a drag on it ([BottomSheet]).
  return AnimationStyle(curve: Split(from, endCurve: Easing.legacyDecelerate));
}

/// The colours of the caller, as a bottom sheet keeps them.
CapturedThemes sheetThemesOf(BuildContext context) =>
    InheritedTheme.capture(from: context, to: Navigator.of(context).context);
