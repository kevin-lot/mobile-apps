/// The Riverpod providers of the apps: their setting, and the stores that
/// they follow.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Recomputes the provider of [ref] whenever [source] notifies, and stops
/// following it when the provider is disposed.
void follow(Ref ref, Listenable source) {
  void changed() => ref.invalidateSelf();
  source.addListener(changed);
  ref.onDispose(() => source.removeListener(changed));
}

/// The `retry` of a `ProviderScope`. The user starts a new try: the retry of
/// Riverpod shows the location question again, and its timers break the tests.
Duration? noRetry(int retryCount, Object error) => null;
