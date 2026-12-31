/// Reads a result in a test: the other case is a bug of the test.
library;

import 'result.dart';

F failureOf<F extends Failure>(Result<Object?, F> result) {
  return switch (result) {
    Err(:final failure) => failure,
    Ok(:final value) => throw StateError('No failure, but $value'),
  };
}

T valueOf<T>(Result<T, Failure> result) {
  return switch (result) {
    Err(:final failure) => throw StateError('No value: ${failure.message}'),
    Ok(:final value) => value,
  };
}
