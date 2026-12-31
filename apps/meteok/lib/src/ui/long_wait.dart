/// A wait that the setting "Slow loading" can make longer.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../slow_loading.dart';

/// Tells [builder] if its animation shows: while [waiting], and with "Slow
/// loading" at least [SlowLoading.shortest] for each [run].
class LongWait extends ConsumerStatefulWidget {
  const LongWait({
    super.key,
    required this.builder,
    required this.run,
    required this.waiting,
  });

  final Widget Function(BuildContext context, {required bool held}) builder;

  /// Another value starts the shortest time, once the [TickerMode] is on: a
  /// page out of the screen does not use it. Null starts nothing.
  final int? run;

  /// The data are not there.
  final bool waiting;

  @override
  ConsumerState<LongWait> createState() {
    return _LongWaitState();
  }
}

class _LongWaitState extends ConsumerState<LongWait> {
  /// The shortest time must count, and waits for the [TickerMode].
  var _pending = false;

  /// Null while the shortest time does not count.
  Timer? _timer;

  @override
  Widget build(BuildContext context) {
    final slow = ref.watch(slowLoadingProvider);
    return widget.builder(
      context,
      held: widget.waiting || slow && (_pending || _timer != null),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(LongWait oldWidget) {
    super.didUpdateWidget(oldWidget);
    _pending |= widget.run != null && widget.run != oldWidget.run;
    _follow();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _pending = widget.run != null;
  }

  void _follow() {
    if (!TickerMode.valuesOf(context).enabled || !_pending) return;
    _pending = false;
    if (!ref.read(slowLoadingProvider)) return;
    _timer?.cancel();
    _timer = Timer(
      SlowLoading.shortest,
      () => setState(() => _timer = null),
    );
  }
}
