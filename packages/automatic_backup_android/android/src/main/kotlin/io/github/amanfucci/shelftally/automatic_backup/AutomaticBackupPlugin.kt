package io.github.amanfucci.shelftally.automatic_backup

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry.ActivityResultListener
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

class AutomaticBackupPlugin : FlutterPlugin, ActivityAware, ActivityResultListener {
    private lateinit var channel: MethodChannel
    private lateinit var resolver: ContentResolver
    private var activityBinding: ActivityPluginBinding? = null
    private var pickerResult: MethodChannel.Result? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        resolver = binding.applicationContext.contentResolver
        channel = MethodChannel(binding.binaryMessenger, "io.github.amanfucci.shelftally/automatic_backup")
        channel.setMethodCallHandler(::onMethodCall)
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickFolder" -> pickFolder(result)
            "tryLockDatabase" -> {
                val acquired = databaseLockOwner == null
                if (acquired) databaseLockOwner = this
                result.success(acquired)
            }
            "unlockDatabase" -> {
                if (databaseLockOwner === this) databaseLockOwner = null
                result.success(null)
            }
            "releaseFolder" -> runOnStorageThread(result) {
                val uri = Uri.parse(requireNotNull(call.argument<String>("uri")))
                resolver.releasePersistableUriPermission(uri, folderPermission)
            }
            "writeBackup" -> runOnStorageThread(result) {
                val uri = Uri.parse(requireNotNull(call.argument<String>("uri")))
                val source = File(requireNotNull(call.argument<String>("source")))
                val date = requireNotNull(call.argument<String>("date"))
                val limit = requireNotNull(call.argument<Number>("limit")).toLong()
                require(datePattern.matches(date) && limit > 0)
                BackupDocuments(resolver, uri).save(source, date, limit)
            }
            else -> result.notImplemented()
        }
    }

    private fun pickFolder(result: MethodChannel.Result) {
        val activity = activityBinding?.activity
        if (activity == null || pickerResult != null) {
            result.error("folder_picker_unavailable", null, null)
            return
        }
        pickerResult = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
                folderPermission or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
            activity.startActivityForResult(intent, folderRequest)
        } catch (error: Exception) {
            pickerResult = null
            result.error("folder_picker_unavailable", error.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != folderRequest) return false
        val result = pickerResult ?: return false
        pickerResult = null
        if (resultCode != Activity.RESULT_OK || data == null || data.data == null) {
            result.success(null)
            return true
        }
        val uri = requireNotNull(data.data)
        storageExecutor.execute {
            try {
                check((data.flags and folderPermission) == folderPermission)
                val folder = DocumentsContract.buildDocumentUriUsingTree(
                    uri, DocumentsContract.getTreeDocumentId(uri),
                )
                val projection = arrayOf(Document.COLUMN_DISPLAY_NAME, Document.COLUMN_FLAGS)
                val name = resolver.query(folder, projection, null, null, null)?.use {
                    if (it.moveToFirst() && (it.getInt(1) and Document.FLAG_DIR_SUPPORTS_CREATE) != 0) {
                        it.getString(0)
                    } else {
                        null
                    }
                }
                    ?: throw IOException("The selected folder is unavailable")
                resolver.takePersistableUriPermission(uri, folderPermission)
                result.success(mapOf("uri" to uri.toString(), "name" to name))
            } catch (error: Exception) {
                result.error("folder_unavailable", error.message, null)
            }
        }
        return true
    }

    private fun runOnStorageThread(result: MethodChannel.Result, action: () -> Unit) {
        storageExecutor.execute {
            try {
                action()
                result.success(null)
            } catch (error: SecurityException) {
                result.error("folder_permission_lost", error.message, null)
            } catch (error: Exception) {
                result.error("backup_storage_error", error.message, null)
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        if (databaseLockOwner === this) databaseLockOwner = null
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        onDetachedFromActivityForConfigChanges()
        pickerResult?.success(null)
        pickerResult = null
    }

    private companion object {
        const val folderRequest = 48701
        const val folderPermission = Intent.FLAG_GRANT_READ_URI_PERMISSION or
            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        val datePattern = Regex("[0-9]{4}-[0-9]{2}-[0-9]{2}")
        val storageExecutor = Executors.newSingleThreadExecutor()
        var databaseLockOwner: AutomaticBackupPlugin? = null
    }
}
