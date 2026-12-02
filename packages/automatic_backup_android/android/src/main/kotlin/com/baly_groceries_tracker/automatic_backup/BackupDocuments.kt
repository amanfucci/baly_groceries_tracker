package com.baly_groceries_tracker.automatic_backup

import android.content.ContentResolver
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import java.io.File
import java.io.IOException

internal class BackupDocuments(private val resolver: ContentResolver, private val tree: Uri) {
    fun save(source: File, date: String, limit: Long) {
        val root = DocumentsContract.buildDocumentUriUsingTree(
            tree, DocumentsContract.getTreeDocumentId(tree),
        )
        val folder = children(root).firstOrNull {
            it.name == folderName && it.isDirectory
        }?.uri ?: create(root, Document.MIME_TYPE_DIR, folderName)
        val fileName = "${backupPrefix}${date}.json"
        val documents = children(folder)

        // Remove remnants of an interrupted write before reusing its staging name.
        documents.filter { !it.isDirectory && it.name == pendingName }.forEach { delete(it.uri) }
        val backups = documents.filterTo(mutableListOf()) {
            !it.isDirectory && backupFilePattern.matches(it.name)
        }
        if (backups.none { it.name == fileName }) {
            val saved = saveCompletedFile(source, folder, fileName)
            backups.add(Child(saved, fileName, false))
        }

        // A retry can finish rotation even when today's snapshot already exists.
        val excess = backups.size.toLong() - limit
        if (excess > 0) {
            backups.sortedBy { it.name }.take(excess.toInt()).forEach { delete(it.uri) }
        }
    }

    private fun saveCompletedFile(source: File, folder: Uri, name: String): Uri {
        val pending = create(folder, "application/octet-stream", pendingName)
        try {
            source.inputStream().use { input ->
                val output = resolver.openOutputStream(pending, "w")
                    ?: throw IOException("The backup document could not be opened")
                output.use { input.copyTo(it) }
            }
            return DocumentsContract.renameDocument(resolver, pending, name)
                ?: throw IOException("The backup document could not be renamed")
        } catch (error: Exception) {
            runCatching { delete(pending) }
            throw error
        }
    }

    private fun children(folder: Uri): List<Child> {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            tree, DocumentsContract.getDocumentId(folder),
        )
        val projection = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
        )
        return resolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    val uri = DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0))
                    add(Child(uri, cursor.getString(1), cursor.getString(2) == Document.MIME_TYPE_DIR))
                }
            }
        } ?: throw IOException("The backup folder could not be listed")
    }

    private fun create(parent: Uri, mime: String, name: String): Uri =
        DocumentsContract.createDocument(resolver, parent, mime, name)
            ?: throw IOException("The backup document could not be created")

    private fun delete(uri: Uri) {
        if (!DocumentsContract.deleteDocument(resolver, uri)) {
            throw IOException("The old backup document could not be deleted")
        }
    }

    private data class Child(val uri: Uri, val name: String, val isDirectory: Boolean)

    private companion object {
        const val folderName = "Baly Groceries Tracker Backups"
        const val backupPrefix = "baly_groceries_tracker_auto_"
        const val pendingName = "${backupPrefix}pending"
        val backupFilePattern = Regex("${backupPrefix}[0-9]{4}-[0-9]{2}-[0-9]{2}\\.(db|json)")
    }
}
