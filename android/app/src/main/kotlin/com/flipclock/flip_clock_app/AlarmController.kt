package com.flipclock.flip_clock_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build

object AlarmController {
    const val ACTION_DISMISS_ALARM = "com.flipclock.flip_clock_app.DISMISS_ALARM"
    private const val CHANNEL_ID = "flip_flop_timer_alarm"
    private const val NOTIFICATION_ID = 5501

    private var activeRingtone: Ringtone? = null
    var onDismissedCallback: (() -> Unit)? = null
    var pendingDismiss: Boolean = false

    fun resolveAlarmUri(context: Context, uriString: String?): Uri? {
        if (!uriString.isNullOrBlank()) return Uri.parse(uriString)
        RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)?.let { return it }
        try {
            val manager = RingtoneManager(context)
            manager.setType(RingtoneManager.TYPE_ALARM)
            val cursor = manager.cursor
            if (cursor != null) {
                try {
                    if (cursor.moveToFirst()) {
                        return manager.getRingtoneUri(cursor.position)
                    }
                } finally {
                    cursor.close()
                }
            }
        } catch (_: Exception) {}
        return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
    }

    fun playSound(
        context: Context,
        uriString: String?,
        loop: Boolean
    ) {
        stopRingtoneOnly()
        try {
            val uri = resolveAlarmUri(context, uriString) ?: return
            val ringtone = RingtoneManager.getRingtone(context.applicationContext, uri) ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                ringtone.audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                ringtone.isLooping = loop
            }
            activeRingtone = ringtone
            ringtone.play()
        } catch (_: Exception) {}
    }

    fun stopRingtoneOnly() {
        try {
            activeRingtone?.let { r ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    r.isLooping = false
                }
                r.stop()
            }
        } catch (_: Exception) {}
        activeRingtone = null
    }

    fun dismissAlarm(context: Context, notifyFlutter: Boolean = false) {
        stopRingtoneOnly()
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(NOTIFICATION_ID)
        } catch (_: Exception) {}

        if (notifyFlutter) {
            val cb = onDismissedCallback
            if (cb != null) {
                cb.invoke()
            } else {
                pendingDismiss = true
            }
        }
    }

    fun showAlarmNotification(
        context: Context,
        title: String,
        body: String
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        ensureChannel(nm)

        val openIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val openPendingIntent = PendingIntent.getActivity(
            context,
            10,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val dismissIntent = Intent(context, AlarmActionReceiver::class.java).apply {
            action = ACTION_DISMISS_ALARM
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(
            context,
            11,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val dismissAction = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Notification.Action.Builder(
                null,
                "Dismiss",
                dismissPendingIntent
            ).build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Action.Builder(
                android.R.drawable.ic_menu_close_clear_cancel,
                "Dismiss",
                dismissPendingIntent
            ).build()
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_MAX)
        }

        val notification = builder
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openPendingIntent)
            .setDeleteIntent(dismissPendingIntent)
            .setAutoCancel(true)
            .setOngoing(true)
            .addAction(dismissAction)
            .build()

        try {
            nm.notify(NOTIFICATION_ID, notification)
        } catch (_: Exception) {}
    }

    private fun ensureChannel(nm: NotificationManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Timer Alarm Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Heads-up popup when a Flip Flop Clock timer completes"
                enableVibration(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                // Sound is managed directly by AlarmController so Dismiss stops it immediately.
                setSound(null, null)
            }
            nm.createNotificationChannel(channel)
        }
    }
}

class AlarmActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == AlarmController.ACTION_DISMISS_ALARM) {
            AlarmController.dismissAlarm(context, notifyFlutter = true)
        }
    }
}
