package me.kevinlot.podkast.folder

// The id of a file or of a folder in the documents provider of Android, for
// example "primary:Podcasts".
@JvmInline
value class DocumentId(
    val value: String,
)

// The path of a file or of a folder of the phone: no "/" at the end.
@JvmInline
value class FilePath(
    val value: String,
) {
    init {
        require(
            isPath(value),
        ) { "Not the path of a file: $value" }
    }

    val name: String
        get() {
            return value.substringAfterLast('/')
        }
}

// The path of the folder that the user picks: no "/" at the end.
@JvmInline
value class RootFolder(
    val value: String,
) {
    companion object {
        fun parseOrNull(value: String): RootFolder? {
            return if (isPath(value)) RootFolder(value) else null
        }
    }

    init {
        require(
            isPath(value),
        ) { "Not the path of a folder: $value" }
    }
}

private fun isPath(value: String): Boolean {
    return value.startsWith('/') && !value.endsWith('/')
}
