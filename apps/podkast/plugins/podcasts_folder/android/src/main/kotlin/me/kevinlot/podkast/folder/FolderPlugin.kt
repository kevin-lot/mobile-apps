package me.kevinlot.podkast.folder

import android.net.Uri
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.io.FileNotFoundException

// The files of the podcasts folder, for AndroidFolderAccess in Dart. A plugin:
// Flutter adds it to each engine, also to the new one of audio_service.
class FolderPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val folder = PodcastsFolder(binding.applicationContext.contentResolver)
        // On other threads, more than one at a time: a long copy does not
        // hold the other calls.
        val options = BinaryMessenger
            .TaskQueueOptions()
            .setIsSerial(false)
        val queue = binding
            .binaryMessenger
            .makeBackgroundTaskQueue(options)
        channel = MethodChannel(binding.binaryMessenger, "podkast/folder", StandardMethodCodec.INSTANCE, queue).apply {
            setMethodCallHandler { call, result -> answer(folder, call, result) }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    private fun answer(
        folder: PodcastsFolder,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        fun <T : Any> required(name: String): T = call.argument<T>(name) ?: error("AndroidFolderAccess gives $name to ${call.method}")

        fun text(name: String) = required<String>(name)
        try {
            when (call.method) {
                "delete" -> result.success(folder.delete(Uri.parse(text("url"))))
                "files" -> result.success(folder.files(RootFolder(text("root")), FilePath(text("path")), required("recursive")))
                "granted" -> result.success(folder.granted()?.value)
                "hasAccess" -> result.success(folder.hasAccess(RootFolder(text("folder"))))
                "open" -> result.success(folder.open(required<List<String>>("urls").map(Uri::parse)))
                "read" -> result.success(folder.read(Uri.parse(text("url")), call.argument<String>("known")))
                "release" -> {
                    folder.release()
                    result.success(null)
                }
                "save" -> {
                    folder.save(RootFolder(text("root")), File(text("source")), FilePath(text("path")), text("part"))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: SecurityException) {
            // The access was taken back.
            result.error("refused", e.message, null)
        } catch (e: FileNotFoundException) {
            result.error("missing", e.message, null)
        } catch (e: IllegalArgumentException) {
            // The documents provider says it so when a folder is gone.
            result.error("missing", e.message, null)
        } catch (e: Exception) {
            result.error("failed", e.message, null)
        }
    }
}
