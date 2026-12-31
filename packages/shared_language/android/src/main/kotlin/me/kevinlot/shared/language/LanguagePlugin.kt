package me.kevinlot.shared.language

import android.app.LocaleManager
import android.os.LocaleList
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

// The language of the app in Android, for AppLanguage in Dart. Android keeps the choice, and its own
// settings show the same one.
class LanguagePlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val manager = binding
            .applicationContext
            .getSystemService(LocaleManager::class.java)
        channel = MethodChannel(
            binding.binaryMessenger,
            "shared_language",
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "choose" -> {
                        // No tag: an empty list, the language of the phone.
                        manager.applicationLocales = LocaleList.forLanguageTags(call.arguments<String>())
                        result.success(null)
                    }
                    // A tag can have a region, as fr-FR: the apps need only the language.
                    "chosen" -> result.success(manager.applicationLocales.get(0)?.language)
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }
}
