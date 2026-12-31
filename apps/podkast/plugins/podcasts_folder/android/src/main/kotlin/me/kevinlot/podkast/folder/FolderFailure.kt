package me.kevinlot.podkast.folder

import io.flutter.plugin.common.MethodChannel

// Why Android does not read or write the podcasts folder.
sealed interface FolderFailure : Failure {
    // Nothing at this path or this address.
    data class Missing(
        val place: String,
    ) : FolderFailure {
        override val message = "Nothing at $place"
    }

    // Android refuses, or a copy is cut.
    data class NotDone(
        override val message: String,
    ) : FolderFailure

    // The user took the access back.
    data class Refused(
        override val message: String,
    ) : FolderFailure

    data object Unsupported : FolderFailure {
        override val message = "It is not in the main storage of the phone."
    }
}

// Gives outcome to Dart: folder_access.dart reads these codes.
fun MethodChannel.Result.answer(outcome: Outcome<Any?, FolderFailure>) {
    when (outcome) {
        is Outcome.Err -> error(
            codeOf(outcome.failure),
            outcome.failure.message,
            null,
        )
        is Outcome.Ok -> success(outcome.value)
    }
}

private fun codeOf(failure: FolderFailure): String {
    return when (failure) {
        is FolderFailure.Missing -> "missing"
        is FolderFailure.NotDone -> "failed"
        is FolderFailure.Refused -> "refused"
        is FolderFailure.Unsupported -> "unsupported"
    }
}
