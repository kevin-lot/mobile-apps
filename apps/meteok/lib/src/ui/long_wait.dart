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

  /// The shortest time counts from the build where it becomes true.
  final bool starts;

  /// The data are not there.
  final bool waiting;

  @override
  ConsumerState<LongWait> createState() => _LongWaitState();
}

class _LongWaitState extends ConsumerState<LongWait> {
  /// Null when the shortest time is over.
  Timer? _timer;

  @override
  Widget build(BuildContext context) {
    final slow = ref.watch(slowLoadingProvider);
    return widget.builder(
      context,
      held: widget.waiting || slow && _timer != null,
    );
  }

  @override
  void didUpdateWidget(LongWait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.starts && !oldWidget.starts) _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.starts) _start();
  }

  void _start() {
    if (!ref.read(slowLoadingProvider)) return;
    _timer?.cancel();
    _timer = Timer(SlowLoading.shortest, () => setState(() => _timer = null));
  }
}
