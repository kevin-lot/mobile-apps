package me.kevinlot.podkast.folder

import android.content.ContentResolver
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.util.Log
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
        const val NO_DESCRIPTOR = -1
        const val PRIMARY = "primary:"
        const val TAG = "PodcastsFolder"
    }

    private val storage = Environment
        .getExternalStorageDirectory()
        .path

    fun delete(file: Uri): Outcome<Boolean, FolderFailure> {
        return asked(
            "$file",
        ) { DocumentsContract.deleteDocument(resolver, file) }
    }

    // The files directly in the folder at path and, when recursive, in all its
    // folders. The folder is the root, or is in it.
    fun files(
        root: RootFolder,
        path: FilePath,
        recursive: Boolean,
    ): Outcome<List<Map<String, Any>>, FolderFailure> {
        val tree = treeOf(root) ?: return Outcome.Err(FolderFailure.Missing(path.value))
        val id = idOf(path.value) ?: return Outcome.Err(FolderFailure.Missing(path.value))
        val found = mutableListOf<Map<String, Any>>()
        val folders = ArrayDeque(listOf(id to path))
        while (folders.isNotEmpty()) {
            val (folderId, folder) = folders.removeFirst()
            for (entry in children(tree, folderId).valueOr { return it }) {
                val entryPath = FilePath("${folder.value}/${entry.name}")
                if (entry.isFolder) {
                    if (recursive) folders += entry.id to entryPath
                    continue
                }
                found += mapOf(
                    "modified" to entry.modified,
                    "path" to entryPath.value,
                    "size" to entry.size,
                )
            }
        }
        return Outcome.Ok(found)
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
    fun keep(tree: Uri): Outcome<RootFolder, FolderFailure> {
        val path = pathOf(tree) ?: return Outcome.Err(FolderFailure.Unsupported)
        return asked(
            path.value,
        ) {
            resolver.takePersistableUriPermission(tree, ACCESS)
            releaseAllBut(tree)
            path
        }
    }

    // A descriptor for each file, that the caller closes, or NO_DESCRIPTOR for
    // a file that does not open.
    fun open(files: List<Uri>): List<Int> {
        return files.map { file ->
            when (val opened = asked(
                "$file",
            ) { resolver.openFileDescriptor(file, "r")?.detachFd() }) {
                is Outcome.Err -> NO_DESCRIPTOR
                is Outcome.Ok -> opened.value ?: NO_DESCRIPTOR
            }
        }
    }

    fun pickIntent(current: RootFolder): Intent {
        return Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(ACCESS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            val id = idOf(current.value) ?: return@apply
            putExtra(
                DocumentsContract.EXTRA_INITIAL_URI,
                DocumentsContract.buildDocumentUri(AUTHORITY, id.value),
            )
        }
    }

    // The version of an image, and its bytes when it is not the known version.
    fun read(
        image: Uri,
        known: String?,
    ): Outcome<Map<String, Any?>, FolderFailure> {
        val columns = arrayOf(
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
        val row = asked(
            "$image",
        ) { resolver.query(image, columns, null, null, null) }.valueOr { return it }
        val version = row?.use { it.takeIf(Cursor::moveToFirst)?.run { "${getLong(0)}-${getLong(1)}" } }
            ?: return Outcome.Err(FolderFailure.Missing("$image"))
        if (version == known) return Outcome.Ok(mapOf("version" to version))
        val bytes = asked(
            "$image",
        ) { resolver.openInputStream(image)?.use { it.readBytes() } }
            .valueOr { return it }
            ?: return Outcome.Err(FolderFailure.Missing("$image"))
        return Outcome.Ok(mapOf(
            "bytes" to bytes,
            "version" to version,
        ))
    }

    // Gives every access back to Android.
    fun release(): Outcome<Unit, FolderFailure> {
        return asked(storage) { releaseAllBut(null) }
    }

    // Copies source to the new file at path, through the file named part: a
    // copy cut short never has the final name.
    fun save(
        root: RootFolder,
        source: File,
        path: FilePath,
        part: String,
    ): Outcome<Unit, FolderFailure> {
        val tree = treeOf(root) ?: return Outcome.Err(FolderFailure.Missing(root.value))
        val name = path.name
        val folder = makeFolder(
            tree,
            root,
            FilePath(path.value.substringBeforeLast('/')),
        ).valueOr { return it }
        val entries = children(tree, folder).valueOr { return it }
        // Android would give the copy another name, for example "name (1)".
        if (entries.any { it.name.equals(name, ignoreCase = true) }) return Outcome.Err(FolderFailure.NotDone(
            "$name is there already",
        ))
        var copy = create(
            document(tree, folder),
            typeOf(part),
            part,
        ).valueOr { return it }
        var isSaved = false
        try {
            write(source, copy).valueOr { return it }
            copy = rename(copy, name).valueOr { return it }
            if (nameOf(copy) != name) return Outcome.Err(FolderFailure.NotDone(
                "$name was saved as ${nameOf(copy)}",
            ))
            isSaved = true
            return Outcome.Ok(Unit)
        } finally {
            if (!isSaved) deleteQuietly(copy)
        }
    }

    // The answer of Android to call, for the file or the folder at place. Its
    // documents provider tells some failures with the types of a bug.
    @Suppress("hardening:catch_only_exception")
    private fun <T> asked(
        place: String,
        call: () -> T,
    ): Outcome<T, FolderFailure> {
        return try {
            Outcome.Ok(call())
        } catch (_: FileNotFoundException) {
            Outcome.Err(FolderFailure.Missing(place))
        } catch (e: IOException) {
            Outcome.Err(FolderFailure.NotDone(e.message ?: "$e"))
        } catch (_: IllegalArgumentException) {
            // The folder is gone.
            Outcome.Err(FolderFailure.Missing(place))
        } catch (e: IllegalStateException) {
            // The disk refuses to make, to rename or to delete.
            Outcome.Err(FolderFailure.NotDone(e.message ?: "$e"))
        } catch (e: SecurityException) {
            Outcome.Err(FolderFailure.Refused(e.message ?: "$e"))
        }
    }

    private fun children(
        tree: Uri,
        id: DocumentId,
    ): Outcome<List<Entry>, FolderFailure> {
        val columns = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
        val address = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id.value)
        val cursor = asked(
            id.value,
        ) { resolver.query(address, columns, null, null, null) }
            .valueOr { return it }
            ?: return Outcome.Err(FolderFailure.Missing(id.value))
        val entries = cursor.use {
            buildList {
                while (it.moveToNext()) {
                    val isFolder = it.getString(2) == Document.MIME_TYPE_DIR
                    add(Entry(
                        DocumentId(it.getString(0)),
                        it.getString(1),
                        isFolder,
                        it.getLong(3),
                        it.getLong(4),
                    ))
                }
            }
        }
        return Outcome.Ok(entries)
    }

    private fun create(
        folder: Uri,
        type: String,
        name: String,
    ): Outcome<Uri, FolderFailure> {
        val created = asked(
            name,
        ) { DocumentsContract.createDocument(resolver, folder, type, name) }
            .valueOr { return it }
            ?: return Outcome.Err(FolderFailure.NotDone("$name refused"))
        return Outcome.Ok(created)
    }

    private fun deleteQuietly(file: Uri) {
        when (val deleted = delete(file)) {
            // The next download into this folder deletes it.
            is Outcome.Err -> Log.w(TAG, deleted.failure.message)
            is Outcome.Ok -> return
        }
    }

    private fun document(
        tree: Uri,
        id: DocumentId,
    ): Uri {
        return DocumentsContract.buildDocumentUriUsingTree(tree, id.value)
    }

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
    ): Outcome<DocumentId, FolderFailure> {
        var id = idOf(root.value) ?: return Outcome.Err(FolderFailure.Missing(root.value))
        for (name in path.value.removePrefix(root.value).split('/').filter { it.isNotEmpty() }) {
            val entries = children(tree, id).valueOr { return it }
            val existing = entries.firstOrNull { it.isFolder && it.name.equals(name, ignoreCase = true) }
            id = existing?.id
                ?: DocumentId(DocumentsContract.getDocumentId(
                    create(
                        document(tree, id),
                        Document.MIME_TYPE_DIR,
                        name,
                    ).valueOr { return it },
                ))
        }
        return Outcome.Ok(id)
    }

    private fun nameOf(file: Uri): String {
        return DocumentsContract
            .getDocumentId(file)
            .substringAfterLast('/')
    }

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

    private fun rename(
        file: Uri,
        name: String,
    ): Outcome<Uri, FolderFailure> {
        val renamed = asked(
            "$file",
        ) { DocumentsContract.renameDocument(resolver, file, name) }
            .valueOr { return it }
            ?: return Outcome.Err(FolderFailure.NotDone("$name refused"))
        return Outcome.Ok(renamed)
    }

    private fun treeOf(folder: RootFolder): Uri? {
        return idOf(folder.value)?.let { DocumentsContract.buildTreeDocumentUri(AUTHORITY, it.value) }
    }

    // Android adds an extension to a name that does not match its type.
    private fun typeOf(name: String): String {
        return MimeTypeMap
            .getSingleton()
            .getMimeTypeFromExtension(name.substringAfterLast('.').lowercase())
            ?: "application/octet-stream"
    }

    private fun write(
        source: File,
        copy: Uri,
    ): Outcome<Unit, FolderFailure> {
        val size = asked(
            "$source",
        ) {
            resolver
                .openOutputStream(copy, "wt")
                ?.use { to -> source.inputStream().use { it.copyTo(to, COPY_BUFFER) } }
        }.valueOr { return it }
        if (size == null) return Outcome.Err(FolderFailure.NotDone(
            "$copy does not open",
        ))
        return Outcome.Ok(Unit)
    }

    private class Entry(
        val id: DocumentId,
        val name: String,
        val isFolder: Boolean,
        val size: Long,
        val modified: Long,
    )
}
