/// A wait that the setting "Slow loading" can make longer.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../slow_loading.dart';

/// Tells [builder] if its animation shows: while [waiting], and with "Slow
/// loading" at least [SlowLoading.shortest] from [starts].
class LongWait extends ConsumerStatefulWidget {
  const LongWait({
    super.key,
    required this.builder,
    required this.starts,
    required this.waiting,
  });

  final Widget Function(BuildContext context, {required bool held}) builder;

  /// The shortest time counts from here, once the [TickerMode] is on: a page
  /// that is out of the screen, or passes by, does not use it.
  final bool starts;

  /// The data are not there.
  final bool waiting;

  @override
  ConsumerState<LongWait> createState() => _LongWaitState();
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
    _pending |= widget.starts && !oldWidget.starts;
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
    _pending = widget.starts;
  }

  void _follow() {
    if (!TickerMode.valuesOf(context).enabled || !_pending) return;
    _pending = false;
    if (!ref.read(slowLoadingProvider)) return;
    _timer?.cancel();
    _timer = Timer(SlowLoading.shortest, () => setState(() => _timer = null));
  }
}
