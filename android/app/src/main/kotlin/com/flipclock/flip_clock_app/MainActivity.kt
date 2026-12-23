package com.flipclock.flip_clock_app

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.RingtoneManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.flipclock.flip_clock_app/system"
    }

    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        requestNotificationPermissionIfNeeded()
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel

        AlarmController.onDismissedCallback = {
            runOnUiThread {
                channel.invokeMethod("onAlarmDismissed", null)
            }
        }

        LiveNotificationHelper.onLiveActionCallback = { kind, action, timerId ->
            runOnUiThread {
                channel.invokeMethod(
                    "onLiveAction",
                    mapOf("kind" to kind, "action" to action, "timerId" to timerId)
                )
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getSystemSounds" -> {
                    try {
                        result.success(loadSystemSounds())
                    } catch (_: Exception) {
                        result.success(emptyList<Map<String, String>>())
                    }
                }
                "playSystemSound" -> {
                    val uriString = call.argument<String>("id")
                    val loop = call.argument<Boolean>("loop") ?: false
                    AlarmController.playSound(this, uriString, loop = loop)
                    result.success(true)
                }
                "showAlarmNotification" -> {
                    val title = call.argument<String>("title") ?: "Time's Up!"
                    val body = call.argument<String>("body") ?: "Tap Dismiss to stop the alarm."
                    AlarmController.showAlarmNotification(this, title, body)
                    result.success(true)
                }
                "stopAlarm" -> {
                    AlarmController.dismissAlarm(this, notifyFlutter = false)
                    result.success(true)
                }
                "vibrate" -> {
                    val ms = call.argument<Int>("durationMs") ?: 80
                    performVibrate(ms.toLong())
                    result.success(true)
                }
                "updateStopwatchNotification" -> {
                    val show = call.argument<Boolean>("show") ?: false
                    if (show) {
                        val isRunning = call.argument<Boolean>("isRunning") ?: false
                        val elapsedMs = (call.argument<Number>("elapsedMs") ?: 0L).toLong()
                        val lapCount = (call.argument<Number>("lapCount") ?: 0).toInt()
                        LiveNotificationHelper.showStopwatch(this, isRunning, elapsedMs, lapCount)
                    } else {
                        LiveNotificationHelper.cancel(this, "stopwatch")
                    }
                    result.success(true)
                }
                "updateTimerNotification" -> {
                    val show = call.argument<Boolean>("show") ?: false
                    if (show) {
                        val timerId = call.argument<String>("timerId")
                        val title = call.argument<String>("title") ?: "Timer"
                        val note = call.argument<String>("note") ?: ""
                        val isRunning = call.argument<Boolean>("isRunning") ?: false
                        val remainingMs = (call.argument<Number>("remainingMs") ?: 0L).toLong()
                        val extraRunning = (call.argument<Number>("extraRunningCount") ?: 0).toInt()
                        LiveNotificationHelper.showTimer(
                            this,
                            timerId,
                            title,
                            note,
                            isRunning,
                            remainingMs,
                            extraRunning
                        )
                    } else {
                        LiveNotificationHelper.cancel(this, "timer")
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                try {
                    requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1001)
                } catch (_: Exception) {}
            }
        }
    }

    override fun onResume() {
        super.onResume()
        if (AlarmController.pendingDismiss) {
            AlarmController.pendingDismiss = false
            methodChannel?.invokeMethod("onAlarmDismissed", null)
        }
        if (LiveNotificationHelper.pendingActions.isNotEmpty()) {
            val copy = LiveNotificationHelper.pendingActions.toList()
            LiveNotificationHelper.pendingActions.clear()
            for ((kind, action, timerId) in copy) {
                methodChannel?.invokeMethod(
                    "onLiveAction",
                    mapOf("kind" to kind, "action" to action, "timerId" to timerId)
                )
            }
        }
    }

    private fun loadSystemSounds(): List<Map<String, String>> {
        val out = mutableListOf<Map<String, String>>()
        val seen = mutableSetOf<String>()

        fun appendDefaults(type: Int, label: String, category: String) {
            val uri = RingtoneManager.getDefaultUri(type) ?: return
            val key = uri.toString()
            if (seen.add(key)) {
                out.add(mapOf("id" to key, "title" to label, "category" to category))
            }
        }

        appendDefaults(RingtoneManager.TYPE_ALARM, "Default Alarm", "Alarm")

        fun scanCategory(type: Int, category: String, limit: Int) {
            val manager = RingtoneManager(this)
            manager.setType(type)
            val cursor = manager.cursor ?: return
            var added = 0
            try {
                while (cursor.moveToNext() && added < limit && out.size < 40) {
                    val uri = manager.getRingtoneUri(cursor.position) ?: continue
                    val title = cursor.getString(RingtoneManager.TITLE_COLUMN_INDEX) ?: continue
                    val key = uri.toString()
                    if (seen.add(key)) {
                        out.add(mapOf("id" to key, "title" to title, "category" to category))
                        added++
                    }
                }
            } finally {
                cursor.close()
            }
        }

        scanCategory(RingtoneManager.TYPE_ALARM, "Alarm", 25)
        appendDefaults(RingtoneManager.TYPE_NOTIFICATION, "Default Notification", "Notification")
        scanCategory(RingtoneManager.TYPE_NOTIFICATION, "Notification", 8)
        return out
    }

    @Suppress("DEPRECATION")
    private fun performVibrate(durationMs: Long) {
        val clamped = durationMs.coerceIn(15L, 600L)
        try {
            val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
            } else {
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator == null || !vibrator.hasVibrator()) return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(
                    VibrationEffect.createOneShot(clamped, VibrationEffect.DEFAULT_AMPLITUDE)
                )
            } else {
                vibrator.vibrate(clamped)
            }
        } catch (_: Exception) {}
    }

    override fun onDestroy() {
        AlarmController.onDismissedCallback = null
        LiveNotificationHelper.onLiveActionCallback = null
        super.onDestroy()
    }
}
