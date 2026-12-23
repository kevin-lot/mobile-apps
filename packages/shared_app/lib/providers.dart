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

/// For the `retry` of a `ProviderScope`. Riverpod 3 retries failed providers
/// by itself. The apps do not: the user starts a new try, a retry of the
/// location permission shows its question again, and pending timers break
/// widget tests.
Duration? noRetry(int retryCount, Object error) => null;
