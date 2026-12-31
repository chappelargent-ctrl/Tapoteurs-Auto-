package com.autotapper.two

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build

internal object SessionNotification {
    private const val CHANNEL_ID = "tap_session"
    private const val NOTIFICATION_ID = 202
    const val ACTION_TOGGLE_PAUSE = "com.autotapper.two.TOGGLE_TAP_PAUSE"
    const val ACTION_STOP = "com.autotapper.two.STOP_TAPPING"

    private data class Labels(
        val active: String,
        val paused: String,
        val pause: String,
        val resume: String,
        val stop: String,
        val taps: String
    )

    fun areNotificationsEnabled(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return Build.VERSION.SDK_INT < 24 || manager.areNotificationsEnabled()
    }

    fun show(context: Context, paused: Boolean, tapCount: Int) {
        if (!areNotificationsEnabled(context)) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Tap session",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Status and controls for an active tap session."
                }
            )
        }
        val labels = labels(context)
        val pauseAction = PendingIntent.getBroadcast(
            context,
            1,
            Intent(context, SessionNotificationActionReceiver::class.java)
                .setAction(ACTION_TOGGLE_PAUSE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val stopAction = PendingIntent.getBroadcast(
            context,
            2,
            Intent(context, SessionNotificationActionReceiver::class.java)
                .setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val openApp = PendingIntent.getActivity(
            context,
            3,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            Notification.Builder(context)
        }
        builder
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle("AUTO TAPPER 2")
            .setContentText(
                "${if (paused) labels.paused else labels.active} · ${labels.taps}: $tapCount"
            )
            .setCategory(Notification.CATEGORY_SERVICE)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openApp)
            .addAction(
                if (paused) android.R.drawable.ic_media_play
                else android.R.drawable.ic_media_pause,
                if (paused) labels.resume else labels.pause,
                pauseAction
            )
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                labels.stop,
                stopAction
            )
        manager.notify(NOTIFICATION_ID, builder.build())
    }

    fun dismiss(context: Context) {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
    }

    private fun labels(context: Context): Labels {
        val language = context.getSharedPreferences("auto_tapper_2", Context.MODE_PRIVATE)
            .getString("language", "fr")
        return when (language) {
            "en" -> Labels("Tapping active", "Paused", "Pause", "Resume", "Stop", "Taps")
            "es" -> Labels("Toques activos", "En pausa", "Pausar", "Reanudar", "Detener", "Toques")
            "pt" -> Labels("Toques ativos", "Pausado", "Pausar", "Retomar", "Parar", "Toques")
            "hi" -> Labels(
                "टैप सक्रिय",
                "रुका हुआ",
                "रोकें",
                "फिर शुरू करें",
                "रोकें",
                "टैप"
            )
            else -> Labels(
                "Tapotement actif",
                "En pause",
                "Pause",
                "Reprendre",
                "Arrêter",
                "Tapotements"
            )
        }
    }
}

class SessionNotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val service = AutoTapAccessibilityService.instance ?: return
        when (intent.action) {
            SessionNotification.ACTION_STOP -> service.stopTapping()
            SessionNotification.ACTION_TOGGLE_PAUSE -> {
                if (service.isTapping) {
                    service.setPaused(!service.isPaused)
                }
            }
        }
    }
}
