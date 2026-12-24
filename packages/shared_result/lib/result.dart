/// What a function that can fail returns: its value, or its failure.
library;

/// Why a function has no value. Each module has a sealed class of its own.
abstract interface class Failure {
  /// For the logs, not for the user.
  String get message;
}

sealed class Result<T, F extends Failure> {
  const Result();

  /// The result of [next], which gets the value of this one.
  Result<U, F> andThen<U>(Result<U, F> Function(T value) next) =>
      switch (this) {
        Err(:final failure) => Err(failure),
        Ok(:final value) => next(value),
      };

  Result<U, F> map<U>(U Function(T value) change) =>
      andThen((value) => Ok(change(value)));
}

final class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure);

  final F failure;
}

final class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value);

  final T value;
}
