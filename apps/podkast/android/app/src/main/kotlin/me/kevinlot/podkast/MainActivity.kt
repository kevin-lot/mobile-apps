package me.kevinlot.podkast

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.StatFs
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.IOException

// Shares the FlutterEngine with audio_service so playback survives
// the activity being destroyed.
class MainActivity : AudioServiceActivity() {
    private val folder by lazy { PodcastsFolder(applicationContext.contentResolver) }

    // Waits for the folder that the user picks.
    private var picking: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Free space where downloads are saved (DeviceStorageSpace).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "podkast/storage").setMethodCallHandler { call, result ->
            if (call.method != "freeBytes") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val path = call.argument<String>("path") ?: filesDir.path
                result.success(StatFs(existingParent(path)).availableBytes)
            } catch (e: IllegalArgumentException) {
                result.error("unavailable", e.message, null)
            }
        }
        // The foreground service while episodes download (DownloadKeepAlive).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "podkast/downloads").setMethodCallHandler { call, result ->
            if (call.method == "release") {
                DownloadService.release(applicationContext)
                result.success(null)
                return@setMethodCallHandler
            }
            if (call.method != "hold") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                DownloadService.hold(applicationContext, call.argument<Int>("count") ?: 1)
                result.success(null)
            } catch (e: IllegalStateException) {
                // ForegroundServiceStartNotAllowedException: in the background.
                result.error("refused", e.message, null)
            }
        }
        // The podcasts folder and its images (AndroidFolderAccess).
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "podkast/folder").setMethodCallHandler { call, result ->
            when (call.method) {
                "canRead" -> result.success(folder.canRead(call.argument<String>("folder")!!))
                "pick" -> pickFolder(call.argument<String>("current"), result)
                else -> result.notImplemented()
            }
        }
        // On another thread: it reads the files of the folder.
        val queue = messenger.makeBackgroundTaskQueue()
        MethodChannel(messenger, "podkast/folder_images", StandardMethodCodec.INSTANCE, queue)
            .setMethodCallHandler(::readImages)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_FOLDER) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = picking ?: return
        picking = null
        val tree = data?.data
        if (resultCode != RESULT_OK || tree == null) {
            result.success(null)
            return
        }
        try {
            result.success(folder.keep(tree))
        } catch (e: IllegalArgumentException) {
            result.error("unsupported", e.message, null)
        } catch (e: SecurityException) {
            result.error("refused", e.message, null)
        }
    }

    // The folder may not exist yet: its parent is on the same disk.
    private fun existingParent(path: String): String {
        var file = java.io.File(path)
        while (!file.exists() && file.parentFile != null) file = file.parentFile!!
        return file.path
    }

    private fun pickFolder(current: String?, result: MethodChannel.Result) {
        if (picking != null) {
            result.error("busy", "The folder picker is already open.", null)
            return
        }
        picking = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(folder.pickIntent(current), PICK_FOLDER)
        } catch (e: ActivityNotFoundException) {
            picking = null
            result.error("unavailable", e.message, null)
        }
    }

    private fun readImages(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "images" -> result.success(
                    folder.images(call.argument<String>("folder")!!, call.argument<Boolean>("subfolders")!!),
                )
                "read" -> result.success(
                    folder.read(Uri.parse(call.argument<String>("url")!!), call.argument<String>("known")),
                )
                else -> result.notImplemented()
            }
        } catch (e: IOException) {
            result.error("unreadable", e.message, null)
        } catch (e: IllegalArgumentException) {
            // A folder that went away during the scan.
            result.error("unreadable", e.message, null)
        } catch (e: SecurityException) {
            // The access was taken back.
            result.error("refused", e.message, null)
        }
    }

    private companion object {
        const val PICK_FOLDER = 4201
    }
}
