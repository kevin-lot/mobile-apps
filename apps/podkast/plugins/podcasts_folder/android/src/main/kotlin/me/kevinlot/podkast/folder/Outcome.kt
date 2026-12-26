package me.kevinlot.podkast.folder

// What a function that can fail returns: the value, or the failure.
sealed interface Outcome<out T, out F : Failure> {
    data class Err<out F : Failure>(
        val failure: F,
    ) : Outcome<Nothing, F>

    data class Ok<out T>(
        val value: T,
    ) : Outcome<T, Nothing>
}

interface Failure {
    // For the logs, not for the user.
    val message: String
}

inline fun <T, F : Failure, R> Outcome<T, F>.map(change: (T) -> R): Outcome<R, F> {
    return when (this) {
        is Outcome.Err -> this
        is Outcome.Ok -> Outcome.Ok(change(value))
    }
}

// The value. The caller returns the failure: valueOr { return it }.
inline fun <T, F : Failure> Outcome<T, F>.valueOr(leave: (Outcome.Err<F>) -> Nothing): T {
    return when (this) {
        is Outcome.Err -> leave(this)
        is Outcome.Ok -> value
    }
}
