/// Work that runs one time for all its callers: see [SharedRun] and
/// [SharedRuns].
library;

/// One run at a time. A call during the run joins it, a call after its end
/// starts another one.
class SharedRun<T> {
  Future<T>? _running;

  /// The run in progress, if any.
  Future<T>? get running {
    return _running;
  }

  /// The run in progress, or a new one of [work].
  Future<T> run(Future<T> Function() work) {
    return _running ??= work().whenComplete(() {
      _running = null;
    });
  }
}

/// One run at a time for each key, as [SharedRun].
class SharedRuns<K, T> {
  final _running = <K, Future<T>>{};

  /// The run in progress for [key], or a new one of [work].
  Future<T> run(
    K key,
    Future<T> Function() work,
  ) {
    return _running[key] ??= work().whenComplete(() {
      // A block: `remove` gives this very future, and `whenComplete` would
      // wait for it, forever.
      _running.remove(key);
    });
  }
}
