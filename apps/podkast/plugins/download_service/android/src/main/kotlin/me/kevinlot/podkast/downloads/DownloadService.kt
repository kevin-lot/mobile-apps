package me.kevinlot.podkast.downloads

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.IBinder

// Android 15 cuts the network of an app in the background: this service keeps the app in the foreground.
// The downloads run in Dart (design/podkast/feature/background-downloads.md).
class DownloadService : Service() {
    companion object {
        private const val CHANNEL_ID = "me.kevinlot.podkast.downloads"
        private const val EXTRA_COUNT = "count"
        private const val NOTIFICATION_ID = 2

        // The starts that Android did not deliver yet. The main thread only, as all the calls here.
        private var pendingStarts = 0

        // Stop as soon as the pending starts are delivered.
        private var released = false

        // A running service gets a new count without a new start: Android can refuse a start from the background.
        @Volatile
        private var running = false

        // Starts the service, or updates the count of its notification.
        // Throws when Android refuses a foreground service: the app is in the background.
        fun hold(
            context: Context,
            count: Int,
        ) {
            released = false
            if (running) {
                context
                    .getSystemService(NotificationManager::class.java)
                    .notify(
                        NOTIFICATION_ID,
                        notification(context, count),
                    )
                return
            }
            val intent = Intent(context, DownloadService::class.java).putExtra(EXTRA_COUNT, count)
            context.startForegroundService(intent)
            pendingStarts++
        }

        fun release(context: Context) {
            // At once: a hold just after must start the service again.
            running = false
            released = true
            // Android kills an app that stops a service before its startForeground: onStartCommand stops it.
            if (pendingStarts > 0) return
            context.stopService(Intent(
                context,
                DownloadService::class.java,
            ))
        }

        // DEFAULT, with no sound and no vibration: design/podkast/notifications.md tells why.
        private fun createChannel(context: Context) {
            val name = context.getString(R.string.download_service_channel)
            val channel = NotificationChannel(
                CHANNEL_ID,
                name,
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            channel.enableVibration(false)
            channel.setSound(null, null)
            context
                .getSystemService(NotificationManager::class.java)
                .createNotificationChannel(channel)
        }

        private fun notification(
            context: Context,
            count: Int,
        ): Notification {
            // The screen of the app: the plugin does not know MainActivity.
            val screen = context
                .packageManager
                .getLaunchIntentForPackage(context.packageName)
            val open = PendingIntent.getActivity(
                context,
                0,
                screen,
                PendingIntent.FLAG_IMMUTABLE,
            )
            createChannel(context)
            return Notification
                .Builder(context, CHANNEL_ID)
                .setContentIntent(open)
                .setContentTitle(context.resources.getQuantityString(
                    R.plurals.download_service_title,
                    count,
                    count,
                ))
                // Shown at once: without it, Android waits 10 s, and short downloads show no notification.
                .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
                .setOngoing(true)
                .setSmallIcon(android.R.drawable.stat_sys_download)
                // The text shows on the lock screen: it says nothing private.
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .build()
        }
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }

    override fun onDestroy() {
        running = false
        super.onDestroy()
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int,
    ): Int {
        val count = intent?.getIntExtra(EXTRA_COUNT, 1) ?: 1
        val notification = notification(this, count)
        running = true
        startForeground(
            NOTIFICATION_ID,
            notification,
            ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
        )
        pendingStarts--
        if (released && pendingStarts == 0) {
            running = false
            stopSelf()
        }
        // Not started again after the app is killed: Dart shows the
        // downloads cut short as failed.
        return START_NOT_STICKY
    }

    // Android 15 stops a dataSync service after 6 hours in a day.
    // The downloads that still run then go on while the app is in front.
    override fun onTimeout(
        startId: Int,
        fgsType: Int,
    ) {
        stopSelf()
    }
}
