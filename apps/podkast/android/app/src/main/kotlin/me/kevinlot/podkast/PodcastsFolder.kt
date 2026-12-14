package me.kevinlot.podkast

import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import java.io.FileNotFoundException

// The access to the images of the podcasts folder, that the user gives when
// they pick it: design/podkast/feature/device-folder.md. Plain paths hide them.
class PodcastsFolder(private val resolver: ContentResolver) {
    private val storage = Environment.getExternalStorageDirectory().path

    fun pickIntent(current: String?): Intent =
        Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            val id = current?.let(::idOf) ?: return@apply
            putExtra(DocumentsContract.EXTRA_INITIAL_URI, DocumentsContract.buildDocumentUri(AUTHORITY, id))
        }

    // Keeps the access to the picked folder, in place of the one before, and
    // gives its path. The scan of the audio files needs a plain path.
    fun keep(tree: Uri): String {
        val path = pathOf(tree) ?: throw IllegalArgumentException("It is not in the main storage of the phone.")
        resolver.takePersistableUriPermission(tree, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        for (old in resolver.persistedUriPermissions) {
            if (old.uri == tree || !old.isReadPermission) continue
            resolver.releasePersistableUriPermission(old.uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        return path
    }

    fun canRead(folder: String): Boolean = treeOf(folder) != null

    // The images directly in the folder and, with subfolders, in each of its
    // folders. None without the access.
    fun images(folder: String, subfolders: Boolean): List<Map<String, String>> {
        val tree = treeOf(folder) ?: return emptyList()
        val id = idOf(folder) ?: return emptyList()
        val entries = children(tree, id)
        val found = imagesIn(tree, folder, entries)
        if (!subfolders) return found
        return found + entries.filter { it.type == Document.MIME_TYPE_DIR }.flatMap {
            imagesIn(tree, "$folder/${it.name}", children(tree, it.id))
        }
    }

    // The version of an image, and its bytes when it is not the known version.
    fun read(image: Uri, known: String?): Map<String, Any?> {
        val columns = arrayOf(Document.COLUMN_SIZE, Document.COLUMN_LAST_MODIFIED)
        val version = resolver.query(image, columns, null, null, null)?.use {
            if (it.moveToFirst()) "${it.getLong(0)}-${it.getLong(1)}" else null
        } ?: throw FileNotFoundException("No image at $image")
        if (version == known) return mapOf("version" to version)
        val bytes = resolver.openInputStream(image)?.use { it.readBytes() }
            ?: throw FileNotFoundException("No image at $image")
        return mapOf("bytes" to bytes, "version" to version)
    }

    private fun children(tree: Uri, id: String): List<Entry> {
        val columns = arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME, Document.COLUMN_MIME_TYPE)
        val folder = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id)
        return resolver.query(folder, columns, null, null, null)?.use {
            buildList {
                while (it.moveToNext()) add(Entry(it.getString(0), it.getString(1), it.getString(2)))
            }
        } ?: emptyList()
    }

    // `primary:Podcasts` for `/storage/emulated/0/Podcasts`.
    private fun idOf(path: String): String? {
        if (!path.startsWith("$storage/")) return null
        return "$PRIMARY${path.removePrefix("$storage/").trimEnd('/')}"
    }

    private fun imagesIn(tree: Uri, folder: String, entries: List<Entry>): List<Map<String, String>> =
        entries.filter { it.type.startsWith("image/") }.map {
            mapOf(
                "folder" to folder,
                "name" to it.name,
                "url" to DocumentsContract.buildDocumentUriUsingTree(tree, it.id).toString(),
            )
        }

    private fun pathOf(tree: Uri): String? {
        val id = DocumentsContract.getTreeDocumentId(tree)
        if (tree.authority != AUTHORITY || !id.startsWith(PRIMARY)) return null
        return "$storage/${id.removePrefix(PRIMARY)}".trimEnd('/')
    }

    // The picked folder that is this folder, or that holds it.
    private fun treeOf(folder: String): Uri? =
        resolver.persistedUriPermissions.filter { it.isReadPermission }.map { it.uri }.firstOrNull {
            val path = pathOf(it) ?: return@firstOrNull false
            folder.trimEnd('/') == path || folder.startsWith("$path/")
        }

    private class Entry(val id: String, val name: String, val type: String)

    private companion object {
        const val AUTHORITY = "com.android.externalstorage.documents"
        const val PRIMARY = "primary:"
    }
}
