import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A row that scrolls to the side, [child], fades at each edge that hides a
/// part of it: the user sees that there is more.
class EdgeFade extends StatefulWidget {
  const EdgeFade({
    super.key,
    required this.child,
  });

  /// The width of the fade, once the row has scrolled this far.
  static const width = 32.0;

  final Widget child;

  @override
  State<EdgeFade> createState() {
    return _EdgeFadeState();
  }
}

class _EdgeFadeState extends State<EdgeFade> {
  /// The width of each fade: 0 with nothing hidden on this side.
  var _end = 0.0;
  var _start = 0.0;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<Notification>(
      onNotification: (notification) {
        switch (notification) {
          case ScrollMetricsNotification(:final metrics):
          case ScrollUpdateNotification(:final metrics):
            _follow(metrics);
        }
        // Not the end: a pull to refresh reads them too.
        return false;
      },
      child: ShaderMask(
        blendMode: .dstIn,
        shaderCallback: (bounds) => LinearGradient(
          colors: [
            _start > 0 ? Colors.transparent : Colors.black,
            Colors.black,
            Colors.black,
            _end > 0 ? Colors.transparent : Colors.black,
          ],
          stops: [0, _start / bounds.width, 1 - _end / bounds.width, 1],
        ).createShader(bounds),
        child: widget.child,
      ),
    );
  }

  void _follow(ScrollMetrics metrics) {
    final start = metrics.extentBefore.clamp(0.0, EdgeFade.width);
    final end = metrics.extentAfter.clamp(0.0, EdgeFade.width);
    if (max(
          (start - _start).abs(),
          (end - _end).abs(),
        ) <
        0.5) {
      return;
    }
    setState(() {
      _start = start;
      _end = end;
    });
  }
}
