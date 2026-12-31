package me.kevinlot.podkast

import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Bundle
import android.system.ErrnoException
import android.system.Os
import android.window.OnBackInvokedDispatcher
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import me.kevinlot.podkast.folder.PodcastsFolder
import me.kevinlot.podkast.folder.RootFolder
import me.kevinlot.podkast.folder.answer
import me.kevinlot.podkast.folder.map
import java.io.File

// Shares the FlutterEngine with audio_service so playback survives
// the activity being destroyed.
class MainActivity : AudioServiceActivity() {
    private companion object {
        const val PICK_FOLDER = 4201

        // Waits for the folder that the user picks. Not in the activity: Android
        // can make another one behind the picker, and the engine stays.
        var picking: MethodChannel.Result? = null
    }

    private val folder by lazy { PodcastsFolder(applicationContext.contentResolver) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Free space where downloads are saved (DeviceStorageSpace).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "podkast/storage",
        ).setMethodCallHandler { call, result ->
            if (call.method != "freeBytes") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val folder = call
                    .argument<String>("path")
                    ?.let(::File)
                    ?: filesDir
                val disk = Os.statvfs(existingParent(folder).path)
                result.success(disk.f_bavail * disk.f_frsize)
            } catch (e: ErrnoException) {
                result.error("unavailable", e.message, null)
            }
        }
        // The link that opened the app (AndroidOpenedLink).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "podkast/link",
        ).setMethodCallHandler { call, result ->
            if (call.method != "take") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            result.success(LinkActivity.takeLink())
        }
        // The folder picker needs the screen (AndroidFolderAccess.pick).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "podkast/folder_picker",
        ).setMethodCallHandler { call, result ->
            if (call.method != "pick") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val current = call.argument<String>("current") ?: error("AndroidFolderAccess.pick gives the current folder")
            pickFolder(RootFolder(current), result)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        if (requestCode != PICK_FOLDER) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        // Null, or the result of an engine that went: the access is kept all
        // the same, and LocalLibrary.findPicked finds it.
        val result = picking
        picking = null
        val tree = data?.data
        if (resultCode != RESULT_OK || tree == null) {
            result?.success(null)
            return
        }
        // Outside of the answer: with no result, Kotlin does not run its arguments.
        val kept = folder.keep(tree)
        result?.answer(kept.map { it.value })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // Back on the first page sends the app to the background: the engine stays (decision 0008).
        // Before Flutter: its callback, more recent, has Back while a page can go back.
        onBackInvokedDispatcher.registerOnBackInvokedCallback(
            OnBackInvokedDispatcher.PRIORITY_DEFAULT,
        ) { moveTaskToBack(true) }
        super.onCreate(savedInstanceState)
    }

    // The folder may not exist yet: its parent is on the same disk.
    private fun existingParent(folder: File): File {
        var file = folder
        while (!file.exists()) file = file.parentFile ?: return file
        return file
    }

    private fun pickFolder(
        current: RootFolder,
        result: MethodChannel.Result,
    ) {
        // A picker that never answered.
        picking?.success(null)
        picking = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(folder.pickIntent(current), PICK_FOLDER)
        } catch (e: ActivityNotFoundException) {
            picking = null
            result.error("unavailable", e.message, null)
        }
    }
}
