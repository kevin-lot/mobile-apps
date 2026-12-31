package me.kevinlot.podkast.downloads

import android.app.ForegroundServiceStartNotAllowedException
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

// The foreground service while episodes download, for DownloadKeepAlive in Dart.
// A plugin: Flutter adds it to each engine, also one with no screen.
class DownloadsPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        channel = MethodChannel(
            binding.binaryMessenger,
            "podkast/downloads",
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "hold" -> hold(
                        context,
                        call.argument<Int>("count") ?: 1,
                        result,
                    )
                    "release" -> {
                        DownloadService.release(context)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    private fun hold(
        context: android.content.Context,
        count: Int,
        result: MethodChannel.Result,
    ) {
        try {
            DownloadService.hold(context, count)
            result.success(null)
        } catch (e: ForegroundServiceStartNotAllowedException) {
            // The app is in the background.
            result.error("refused", e.message, null)
        }
    }
}
