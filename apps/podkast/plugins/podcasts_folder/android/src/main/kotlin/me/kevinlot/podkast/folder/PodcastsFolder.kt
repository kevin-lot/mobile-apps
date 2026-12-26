package me.kevinlot.podkast.folder

import android.content.ContentResolver
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.webkit.MimeTypeMap
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException

// The podcasts folder, read and written with the access that the user gives
// when they pick it: design/podkast/feature/device-folder.md.
class PodcastsFolder(
    private val resolver: ContentResolver,
) {
    private companion object {
        const val ACCESS = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        const val AUTHORITY = "com.android.externalstorage.documents"
        const val COPY_BUFFER = 1024 * 1024
        const val PRIMARY = "primary:"
    }

    private val storage = Environment
        .getExternalStorageDirectory()
        .path

    fun delete(file: Uri): Boolean = DocumentsContract.deleteDocument(resolver, file)

    // The files directly in the folder at path and, when recursive, in all its
    // folders. The folder is the root, or is in it.
    fun files(
        root: RootFolder,
        path: FilePath,
        recursive: Boolean,
    ): List<Map<String, Any>> {
        val tree = treeOf(root) ?: throw FileNotFoundException(path.value)
        val id = idOf(path.value) ?: throw FileNotFoundException(path.value)
        val found = mutableListOf<Map<String, Any>>()
        val folders = ArrayDeque(listOf(id to path))
        while (folders.isNotEmpty()) {
            val (folderId, folder) = folders.removeFirst()
            for (entry in children(tree, folderId)) {
                val entryPath = FilePath("${folder.value}/${entry.name}")
                if (entry.isFolder) {
                    if (recursive) folders += entry.id to entryPath
                    continue
                }
                found += mapOf("modified" to entry.modified, "path" to entryPath.value, "size" to entry.size)
            }
        }
        return found
    }

    // The path of the folder that the app has the access to, if any: keep()
    // leaves one only.
    fun granted(): RootFolder? {
        return resolver
            .persistedUriPermissions
            .filter { it.isReadPermission && it.isWritePermission && DocumentsContract.isTreeUri(it.uri) }
            .firstNotNullOfOrNull { pathOf(it.uri) }
    }

    fun hasAccess(folder: RootFolder): Boolean {
        val tree = treeOf(folder) ?: return false
        return resolver
            .persistedUriPermissions
            .any { it.uri == tree && it.isReadPermission && it.isWritePermission }
    }

    // Keeps the access to the picked folder, in place of the one before, and
    // gives its path.
    fun keep(tree: Uri): RootFolder {
        val path = pathOf(tree) ?: throw IllegalArgumentException("It is not in the main storage of the phone.")
        resolver.takePersistableUriPermission(tree, ACCESS)
        releaseAllBut(tree)
        return path
    }

    // A descriptor for each file, that the caller closes; -1 for a file that
    // does not open.
    fun open(files: List<Uri>): List<Int> {
        return files.map {
            try {
                resolver
                    .openFileDescriptor(it, "r")
                    ?.detachFd()
                    ?: -1
            } catch (_: IOException) {
                -1
            } catch (_: IllegalArgumentException) {
                -1
            } catch (_: SecurityException) {
                // The access was taken back.
                -1
            }
        }
    }

    fun pickIntent(current: RootFolder): Intent {
        return Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(ACCESS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            val id = idOf(current.value) ?: return@apply
            putExtra(DocumentsContract.EXTRA_INITIAL_URI, DocumentsContract.buildDocumentUri(AUTHORITY, id.value))
        }
    }

    // The version of an image, and its bytes when it is not the known version.
    fun read(
        image: Uri,
        known: String?,
    ): Map<String, Any?> {
        val columns = arrayOf(Document.COLUMN_SIZE, Document.COLUMN_LAST_MODIFIED)
        val version = resolver
            .query(image, columns, null, null, null)
            ?.use { it.takeIf(Cursor::moveToFirst)?.run { "${getLong(0)}-${getLong(1)}" } }
            ?: throw FileNotFoundException("No image at $image")
        if (version == known) return mapOf("version" to version)
        val bytes = resolver
            .openInputStream(image)
            ?.use { it.readBytes() }
            ?: throw FileNotFoundException("No image at $image")
        return mapOf("bytes" to bytes, "version" to version)
    }

    // Gives every access back to Android.
    fun release() = releaseAllBut(null)

    // Copies source to the new file at path, through the file named part: a
    // copy cut short never has the final name.
    fun save(
        root: RootFolder,
        source: File,
        path: FilePath,
        part: String,
    ) {
        val tree = treeOf(root) ?: throw FileNotFoundException(root.value)
        val name = path.name
        val folder = makeFolder(tree, root, FilePath(path.value.substringBeforeLast('/')))
        // Android would give the copy another name, for example "name (1)".
        if (children(tree, folder).any { it.name.equals(name, ignoreCase = true) }) {
            throw IOException("$name is there already")
        }
        var copy = create(document(tree, folder), typeOf(part), part)
        try {
            val output = resolver.openOutputStream(copy, "wt") ?: throw IOException("$part does not open")
            output.use { to -> source.inputStream().use { it.copyTo(to, COPY_BUFFER) } }
            copy = DocumentsContract.renameDocument(resolver, copy, name) ?: throw IOException("$name refused")
            check(nameOf(copy) == name) { "$name was saved as ${nameOf(copy)}" }
        } catch (e: Exception) {
            deleteQuietly(copy)
            throw e
        }
    }

    private fun children(
        tree: Uri,
        id: DocumentId,
    ): List<Entry> {
        val columns = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
        val address = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id.value)
        val cursor = resolver.query(address, columns, null, null, null) ?: throw FileNotFoundException(id.value)
        return cursor.use {
            buildList {
                while (it.moveToNext()) {
                    val isFolder = it.getString(2) == Document.MIME_TYPE_DIR
                    add(Entry(DocumentId(it.getString(0)), it.getString(1), isFolder, it.getLong(3), it.getLong(4)))
                }
            }
        }
    }

    private fun create(
        folder: Uri,
        type: String,
        name: String,
    ): Uri = DocumentsContract.createDocument(resolver, folder, type, name) ?: throw IOException("$name refused")

    private fun deleteQuietly(file: Uri) {
        try {
            delete(file)
        } catch (_: Exception) {
            // The next download into this folder deletes it.
        }
    }

    private fun document(
        tree: Uri,
        id: DocumentId,
    ): Uri = DocumentsContract.buildDocumentUriUsingTree(tree, id.value)

    // `primary:Podcasts` for `/storage/emulated/0/Podcasts`.
    private fun idOf(path: String): DocumentId? {
        if (!path.startsWith("$storage/")) return null
        return DocumentId("$PRIMARY${path.removePrefix("$storage/")}")
    }

    // The id of the folder at path, created with its parents when missing.
    private fun makeFolder(
        tree: Uri,
        root: RootFolder,
        path: FilePath,
    ): DocumentId {
        var id = idOf(root.value) ?: throw FileNotFoundException(root.value)
        for (name in path.value.removePrefix(root.value).split('/').filter { it.isNotEmpty() }) {
            val existing = children(tree, id).firstOrNull { it.isFolder && it.name.equals(name, ignoreCase = true) }
            id = existing?.id
                ?: DocumentId(DocumentsContract.getDocumentId(create(document(tree, id), Document.MIME_TYPE_DIR, name)))
        }
        return id
    }

    private fun nameOf(file: Uri): String = DocumentsContract.getDocumentId(file).substringAfterLast('/')

    private fun pathOf(tree: Uri): RootFolder? {
        val id = DocumentsContract.getTreeDocumentId(tree)
        if (tree.authority != AUTHORITY || !id.startsWith(PRIMARY)) return null
        return RootFolder.parseOrNull("$storage/${id.removePrefix(PRIMARY)}".trimEnd('/'))
    }

    private fun releaseAllBut(kept: Uri?) {
        for (access in resolver.persistedUriPermissions) {
            if (access.uri == kept) continue
            var flags = 0
            if (access.isReadPermission) flags = flags or Intent.FLAG_GRANT_READ_URI_PERMISSION
            if (access.isWritePermission) flags = flags or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            resolver.releasePersistableUriPermission(access.uri, flags)
        }
    }

    private fun treeOf(folder: RootFolder): Uri? = idOf(folder.value)?.let { DocumentsContract.buildTreeDocumentUri(AUTHORITY, it.value) }

    // Android adds an extension to a name that does not match its type.
    private fun typeOf(name: String): String {
        return MimeTypeMap
            .getSingleton()
            .getMimeTypeFromExtension(name.substringAfterLast('.').lowercase())
            ?: "application/octet-stream"
    }

    private class Entry(
        val id: DocumentId,
        val name: String,
        val isFolder: Boolean,
        val size: Long,
        val modified: Long,
    )
}
