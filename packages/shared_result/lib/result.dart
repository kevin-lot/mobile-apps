/// What a function that can fail returns: its value, or its failure.
library;

sealed class Result<T, F extends Failure> {
  const Result();

  /// The result of [next], which gets the value of this one.
  Result<U, F> andThen<U>(Result<U, F> Function(T value) next) {
    return switch (this) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => next(value),
    };
  }

  Result<U, F> map<U>(U Function(T value) change) {
    return andThen((value) => Ok(change(value)));
  }

  /// The same value, or the failure of another module.
  Result<T, G> mapFailure<G extends Failure>(G Function(F failure) change) {
    return switch (this) {
      Err(:final failure) => Err(change(failure)),
      Ok(:final value) => Ok(value),
    };
  }
}

/// Why a function has no value. Each module has a sealed class of its own.
abstract interface class Failure {
  /// For the logs, not for the user.
  String get message;
}

final class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure);

  final F failure;
}

final class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value);

  final T value;
}
