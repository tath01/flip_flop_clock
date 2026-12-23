package com.flipclock.flip_clock_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

object LiveNotificationHelper {
    private const val CHANNEL_ID = "flip_flop_live_status"
    const val STOPWATCH_NOTIF_ID = 6001
    const val TIMER_NOTIF_ID = 6002

    const val ACTION_LIVE_CONTROL = "com.flipclock.flip_clock_app.LIVE_CONTROL"
    const val EXTRA_KIND = "kind"     // "stopwatch" or "timer"
    const val EXTRA_ACTION = "action" // "lap", "toggle", "reset"
    const val EXTRA_TIMER_ID = "timerId"

    var onLiveActionCallback: ((kind: String, action: String, timerId: String?) -> Unit)? = null
    val pendingActions = mutableListOf<Triple<String, String, String?>>()

    private fun ensureChannel(nm: NotificationManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Running Stopwatch & Timers",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Live ticking stopwatch and timer status"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
            }
            nm.createNotificationChannel(channel)
        }
    }

    private fun openAppPendingIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun actionPendingIntent(
        context: Context,
        requestCode: Int,
        kind: String,
        action: String,
        timerId: String?
    ): PendingIntent {
        val intent = Intent(context, LiveNotificationReceiver::class.java).apply {
            this.action = ACTION_LIVE_CONTROL
            putExtra(EXTRA_KIND, kind)
            putExtra(EXTRA_ACTION, action)
            if (timerId != null) putExtra(EXTRA_TIMER_ID, timerId)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun buildAction(label: String, pendingIntent: PendingIntent): Notification.Action {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Notification.Action.Builder(null, label, pendingIntent).build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Action.Builder(0, label, pendingIntent).build()
        }
    }

    fun showStopwatch(
        context: Context,
        isRunning: Boolean,
        elapsedMs: Long,
        lapCount: Int
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        ensureChannel(nm)

        val whenMs = System.currentTimeMillis() - elapsedMs.coerceAtLeast(0L)
        val subtitle = when {
            isRunning && lapCount > 0 -> "Running · $lapCount lap${if (lapCount == 1) "" else "s"}"
            isRunning -> "Running"
            else -> "Paused · ${formatDuration(elapsedMs)}"
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        builder
            .setSmallIcon(android.R.drawable.ic_menu_recent_history)
            .setContentTitle("Stopwatch")
            .setContentText(subtitle)
            .setContentIntent(openAppPendingIntent(context, 200))
            .setOngoing(isRunning)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setWhen(whenMs)
            .setShowWhen(true)
            .setUsesChronometer(isRunning)
            .addAction(
                buildAction(
                    "Lap",
                    actionPendingIntent(context, 201, "stopwatch", "lap", null)
                )
            )
            .addAction(
                buildAction(
                    if (isRunning) "Pause" else "Resume",
                    actionPendingIntent(context, 202, "stopwatch", "toggle", null)
                )
            )
            .addAction(
                buildAction(
                    "Reset",
                    actionPendingIntent(context, 203, "stopwatch", "reset", null)
                )
            )

        try {
            nm.notify(STOPWATCH_NOTIF_ID, builder.build())
        } catch (_: Exception) {}
    }

    fun showTimer(
        context: Context,
        timerId: String?,
        title: String,
        note: String,
        isRunning: Boolean,
        remainingMs: Long,
        extraRunningCount: Int
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        ensureChannel(nm)

        val safeRemaining = remainingMs.coerceAtLeast(0L)
        val whenMs = System.currentTimeMillis() + safeRemaining
        val displayTitle = if (extraRunningCount > 0) {
            "$title (+$extraRunningCount more)"
        } else {
            title
        }
        val subtitle = when {
            note.isNotBlank() && isRunning -> note
            isRunning -> "Timer running"
            note.isNotBlank() -> "Paused · ${formatDuration(safeRemaining)} · $note"
            else -> "Paused · ${formatDuration(safeRemaining)}"
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        builder
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(displayTitle)
            .setContentText(subtitle)
            .setContentIntent(openAppPendingIntent(context, 210))
            .setOngoing(isRunning)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setWhen(whenMs)
            .setShowWhen(true)
            .setUsesChronometer(isRunning)
            .addAction(
                buildAction(
                    if (isRunning) "Pause" else "Resume",
                    actionPendingIntent(context, 211, "timer", "toggle", timerId)
                )
            )
            .addAction(
                buildAction(
                    "Reset",
                    actionPendingIntent(context, 212, "timer", "reset", timerId)
                )
            )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && isRunning) {
            builder.setChronometerCountDown(true)
        }

        try {
            nm.notify(TIMER_NOTIF_ID, builder.build())
        } catch (_: Exception) {}
    }

    fun cancel(context: Context, kind: String) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        try {
            when (kind) {
                "stopwatch" -> nm.cancel(STOPWATCH_NOTIF_ID)
                "timer" -> nm.cancel(TIMER_NOTIF_ID)
                "all" -> {
                    nm.cancel(STOPWATCH_NOTIF_ID)
                    nm.cancel(TIMER_NOTIF_ID)
                }
            }
        } catch (_: Exception) {}
    }

    private fun formatDuration(ms: Long): String {
        val totalSeconds = (ms / 1000L).coerceAtLeast(0L)
        val h = totalSeconds / 3600L
        val m = (totalSeconds % 3600L) / 60L
        val s = totalSeconds % 60L
        return if (h > 0) {
            String.format("%02d:%02d:%02d", h, m, s)
        } else {
            String.format("%02d:%02d", m, s)
        }
    }
}

class LiveNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != LiveNotificationHelper.ACTION_LIVE_CONTROL) return
        val kind = intent.getStringExtra(LiveNotificationHelper.EXTRA_KIND) ?: return
        val action = intent.getStringExtra(LiveNotificationHelper.EXTRA_ACTION) ?: return
        val timerId = intent.getStringExtra(LiveNotificationHelper.EXTRA_TIMER_ID)

        if (action == "reset") {
            LiveNotificationHelper.cancel(context, kind)
        }
        val callback = LiveNotificationHelper.onLiveActionCallback
        if (callback != null) {
            callback.invoke(kind, action, timerId)
        } else {
            LiveNotificationHelper.pendingActions.add(Triple(kind, action, timerId))
        }
    }
}
