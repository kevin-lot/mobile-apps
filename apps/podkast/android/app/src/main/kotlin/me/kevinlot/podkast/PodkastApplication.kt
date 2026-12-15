package me.kevinlot.podkast

import android.app.Application
import com.ryanheise.audioservice.AudioServicePlugin

// The engine that audio_service shares between the screen and the playback
// service, with the channel of the folder: the service can start alone.
class PodkastApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        AudioServicePlugin.getFlutterEngine(this).plugins.add(FolderPlugin())
    }
}
