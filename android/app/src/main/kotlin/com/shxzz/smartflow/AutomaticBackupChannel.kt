package com.shxzz.smartflow

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.security.MessageDigest

/** Persisted SAF access; all file operations are restricted to our child folder. */
class AutomaticBackupChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val resolver = activity.contentResolver
    private val channel = MethodChannel(messenger, "com.shxzz.smartflow/automatic_backup")
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private var pendingPicker: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "pickDirectory") {
                pickDirectory(result)
            } else if (call.method in setOf("save", "list", "read", "delete")) {
                scope.launch {
                    try {
                        val value = withContext(Dispatchers.IO) {
                            val location = call.argument<String>("directory")
                                ?: throw DirectoryUnavailable()
                            val tree = validateTree(Uri.parse(location))
                            when (call.method) {
                                "save" -> {
                                    val filename = requireFilename(call.argument<String>("filename"))
                                    val bytes = call.argument<ByteArray>("bytes")
                                        ?: throw IOException("Missing backup bytes.")
                                    save(tree, filename, bytes)
                                    null
                                }
                                "list" -> list(tree)
                                "read" -> {
                                    val filename = requireFilename(call.argument<String>("filename"))
                                    val limit = call.argument<Number>("maxBytes")?.toInt()
                                        ?: throw IOException("Missing read limit.")
                                    val parent = managedDirectory(tree, false)
                                        ?: throw IOException("Backup directory is missing.")
                                    val file = findChild(parent, filename)
                                        ?: throw IOException("Backup is missing.")
                                    readLimited(requireFile(file), limit)
                                }
                                else -> {
                                    val filename = requireFilename(call.argument<String>("filename"))
                                    val parent = managedDirectory(tree, false)
                                    val file = parent?.let { findChild(it, filename) }
                                    if (file != null) {
                                        requireFile(file)
                                        if (!DocumentsContract.deleteDocument(resolver, file)) {
                                            throw IOException("Cannot delete old backup.")
                                        }
                                    }
                                    null
                                }
                            }
                        }
                        result.success(value)
                    } catch (error: CancellationException) {
                        throw error
                    } catch (error: SecurityException) {
                        result.error("directory_unavailable", "备份目录权限已失效，请重新选择目录。", null)
                    } catch (error: DirectoryUnavailable) {
                        result.error("directory_unavailable", "备份目录不可用，请重新选择目录。", null)
                    } catch (error: Exception) {
                        // Never forward provider paths or document contents to logs or Dart errors.
                        result.error("operation_failed", "无法完成自动备份文件操作。", null)
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun pickDirectory(result: MethodChannel.Result) {
        if (pendingPicker != null) {
            result.error("picker_busy", "请先完成当前目录选择。", null)
            return
        }
        pendingPicker = result
        try {
            activity.startActivityForResult(
                Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                    addFlags(
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                            Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                            Intent.FLAG_GRANT_PREFIX_URI_PERMISSION,
                    )
                },
                PICK_DIRECTORY,
            )
        } catch (error: Exception) {
            pendingPicker = null
            result.error("picker_failed", "无法打开目录选择器。", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_DIRECTORY) return false
        val result = pendingPicker ?: return true
        pendingPicker = null
        val tree = data?.data
        val returnedFlags = data?.flags ?: 0
        if (resultCode != Activity.RESULT_OK || tree == null) {
            result.success(null)
            return true
        }
        scope.launch {
            try {
                val selection = withContext(Dispatchers.IO) {
                    val required = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    val granted = returnedFlags and required
                    if (granted != required) throw DirectoryUnavailable()
                    resolver.takePersistableUriPermission(tree, granted)
                    val document = rootDocument(validateTree(tree))
                    mapOf("location" to tree.toString(), "label" to displayName(document))
                }
                result.success(selection)
            } catch (error: CancellationException) {
                throw error
            } catch (error: Exception) {
                result.error("directory_unavailable", "目录需要持续读写权限，请重新选择。", null)
            }
        }
        return true
    }

    fun dispose() {
        pendingPicker?.error("picker_cancelled", "目录选择已取消。", null)
        pendingPicker = null
        channel.setMethodCallHandler(null)
        scope.cancel()
    }

    private fun validateTree(tree: Uri): Uri {
        if (tree.scheme != "content" || !DocumentsContract.isTreeUri(tree)) {
            throw DirectoryUnavailable()
        }
        val granted = resolver.persistedUriPermissions.any {
            it.uri == tree && it.isReadPermission && it.isWritePermission
        }
        if (!granted) throw DirectoryUnavailable()
        return tree
    }

    private fun rootDocument(tree: Uri): Uri =
        DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))

    private fun managedDirectory(tree: Uri, create: Boolean): Uri? {
        val root = rootDocument(tree)
        val existing = findChild(root, FOLDER)
        if (existing != null) {
            resolver.query(existing, arrayOf(DocumentsContract.Document.COLUMN_MIME_TYPE), null, null, null)
                ?.use {
                    if (!it.moveToFirst() ||
                        it.getString(0) != DocumentsContract.Document.MIME_TYPE_DIR
                    ) throw DirectoryUnavailable()
                } ?: throw DirectoryUnavailable()
            return existing
        }
        if (!create) return null
        return DocumentsContract.createDocument(
            resolver, root, DocumentsContract.Document.MIME_TYPE_DIR, FOLDER,
        ) ?: throw DirectoryUnavailable()
    }

    private fun children(parent: Uri): Uri = DocumentsContract.buildChildDocumentsUriUsingTree(
        parent, DocumentsContract.getDocumentId(parent),
    )

    private fun findChild(parent: Uri, name: String): Uri? {
        resolver.query(
            children(parent),
            arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID, DocumentsContract.Document.COLUMN_DISPLAY_NAME),
            null, null, null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                if (cursor.getString(1) == name) {
                    return DocumentsContract.buildDocumentUriUsingTree(parent, cursor.getString(0))
                }
            }
        } ?: throw DirectoryUnavailable()
        return null
    }

    private fun displayName(document: Uri): String {
        resolver.query(
            document, arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME), null, null, null,
        )?.use {
            if (it.moveToFirst()) return it.getString(0)
        }
        throw DirectoryUnavailable()
    }

    private fun requireFile(document: Uri): Uri {
        resolver.query(
            document, arrayOf(DocumentsContract.Document.COLUMN_MIME_TYPE), null, null, null,
        )?.use {
            if (!it.moveToFirst() || it.getString(0) == DocumentsContract.Document.MIME_TYPE_DIR) {
                throw IOException("A directory cannot be used as a backup file.")
            }
        } ?: throw DirectoryUnavailable()
        return document
    }

    private fun list(tree: Uri): List<Map<String, Any>> {
        val parent = managedDirectory(tree, false) ?: return emptyList()
        val entries = mutableListOf<Map<String, Any>>()
        resolver.query(
            children(parent),
            arrayOf(
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                DocumentsContract.Document.COLUMN_SIZE,
                DocumentsContract.Document.COLUMN_MIME_TYPE,
            ),
            null, null, null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                if (cursor.getString(2) != DocumentsContract.Document.MIME_TYPE_DIR) {
                    entries.add(
                        mapOf("filename" to cursor.getString(0), "byteCount" to cursor.getLong(1)),
                    )
                }
            }
        } ?: throw DirectoryUnavailable()
        return entries
    }

    private fun save(tree: Uri, filename: String, bytes: ByteArray) {
        val parent = managedDirectory(tree, true) ?: throw DirectoryUnavailable()
        if (findChild(parent, filename) != null) throw IOException("Backup already exists.")
        var pending: Uri? = DocumentsContract.createDocument(
            resolver, parent, "application/zip", "$filename.pending",
        ) ?: throw IOException("Cannot create staging document.")
        try {
            val staging = requireNotNull(pending)
            resolver.openOutputStream(staging, "wt")?.use {
                it.write(bytes)
                it.flush()
            } ?: throw IOException("Cannot open staging document.")
            val expected = MessageDigest.getInstance("SHA-256").digest(bytes)
            val digest = MessageDigest.getInstance("SHA-256")
            resolver.openInputStream(staging)?.use { input ->
                val buffer = ByteArray(16 * 1024)
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    digest.update(buffer, 0, count)
                }
            } ?: throw IOException("Cannot verify staging document.")
            if (!MessageDigest.isEqual(expected, digest.digest())) {
                throw IOException("Backup write verification failed.")
            }
            val published = DocumentsContract.renameDocument(resolver, staging, filename)
                ?: throw IOException("Cannot publish backup.")
            pending = published
            if (displayName(published) != filename) throw IOException("Unexpected backup filename.")
            pending = null
        } finally {
            pending?.let { runCatching { DocumentsContract.deleteDocument(resolver, it) } }
        }
    }

    private fun readLimited(file: Uri, limit: Int): ByteArray {
        if (limit < 1) throw IOException("Invalid read limit.")
        val output = ByteArrayOutputStream()
        resolver.openInputStream(file)?.use { input ->
            val buffer = ByteArray(16 * 1024)
            var total = 0L
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                total += count
                if (total > limit) throw IOException("Backup exceeds read limit.")
                output.write(buffer, 0, count)
            }
        } ?: throw IOException("Cannot open backup.")
        return output.toByteArray()
    }

    private fun requireFilename(value: String?): String =
        value?.takeIf { FILENAME.matches(it) } ?: throw IOException("Invalid automatic backup filename.")

    private class DirectoryUnavailable : IOException()

    companion object {
        private const val PICK_DIRECTORY = 7819
        private const val FOLDER = "SmartFlow-AutoBackups"
        private val FILENAME = Regex(
            "^smartflow-auto-[0-9]{1,20}-[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\\.zip$",
        )
    }
}
