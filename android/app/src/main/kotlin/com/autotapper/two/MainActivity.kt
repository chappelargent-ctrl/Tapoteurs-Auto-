package com.autotapper.two

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    companion object {
        @Volatile
        private var current: MainActivity? = null

        @Volatile
        private var methodChannel: MethodChannel? = null

        fun notifyOverlayPointChanged(index: Int, x: Int, y: Int) {
            current?.runOnUiThread {
                methodChannel?.invokeMethod(
                    "overlayPointChanged",
                    mapOf("index" to index, "x" to x, "y" to y)
                )
            }
        }

        fun notifyOverlayStopped() {
            current?.runOnUiThread {
                methodChannel?.invokeMethod("overlayStopped", null)
            }
        }

        fun notifyTapStateChanged(running: Boolean, paused: Boolean) {
            current?.runOnUiThread {
                methodChannel?.invokeMethod(
                    "tapStateChanged",
                    mapOf("running" to running, "paused" to paused)
                )
            }
        }
    }

    private val channelName = "auto_tapper_2/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        current = this
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel = channel
        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessibilityEnabled" -> result.success(isServiceEnabled())
                    "isOverlayPermissionGranted" -> result.success(Settings.canDrawOverlays(this))
                    "openOverlaySettings" -> {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(null)
                    }
                    "areNotificationsEnabled" ->
                        result.success(SessionNotification.areNotificationsEnabled(this))
                    "openNotificationSettings" -> {
                        val intent = if (Build.VERSION.SDK_INT >= 26) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            }
                        } else {
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName")
                            )
                        }
                        startActivity(intent)
                        result.success(null)
                    }
                    "isOverlayRunning" ->
                        result.success(OverlayControlService.instance != null)
                    "startOverlay" -> {
                        if (!Settings.canDrawOverlays(this)) {
                            result.error(
                                "OVERLAY_PERMISSION_REQUIRED",
                                "Allow AUTO TAPPER 2 to display over other apps in Android settings.",
                                null
                            )
                            return@setMethodCallHandler
                        }
                        try {
                            val arguments = call.arguments as? Map<*, *>
                                ?: throw IllegalArgumentException("Missing overlay configuration.")
                            val positions = arguments["positions"] as? List<*>
                                ?: throw IllegalArgumentException("Missing target positions.")
                            val pointsJson = JSONArray()
                            positions.forEachIndexed { index, value ->
                                val point = value as? Map<*, *>
                                    ?: throw IllegalArgumentException("Invalid target position.")
                                pointsJson.put(
                                    JSONObject()
                                        .put("id", index)
                                        .put(
                                            "x",
                                            (point["x"] as? Number)?.toInt()
                                                ?: throw IllegalArgumentException("Invalid X coordinate.")
                                        )
                                        .put(
                                            "y",
                                            (point["y"] as? Number)?.toInt()
                                                ?: throw IllegalArgumentException("Invalid Y coordinate.")
                                        )
                                        .put("enabled", point["enabled"] as? Boolean ?: true)
                                )
                            }
                            val intent = Intent(this, OverlayControlService::class.java).apply {
                                putExtra("pointsJson", pointsJson.toString())
                                putExtra(
                                    "intervalMs",
                                    (arguments["intervalMs"] as? Number)?.toLong() ?: 500L
                                )
                                putExtra(
                                    "repetitions",
                                    (arguments["repetitions"] as? Number)?.toInt() ?: 0
                                )
                                putExtra(
                                    "durationSeconds",
                                    (arguments["durationSeconds"] as? Number)?.toInt() ?: 0
                                )
                                putExtra(
                                    "sequencePauseMs",
                                    (arguments["pauseBetweenSequencesMs"] as? Number)?.toLong() ?: 0L
                                )
                                putExtra("mode", arguments["mode"] as? String ?: "single")
                                putExtra(
                                    "pointAlpha",
                                    (arguments["opacity"] as? Number)?.toFloat() ?: 0.85f
                                )
                                listOf(
                                    "startLabel", "pauseLabel", "resumeLabel", "stopLabel",
                                    "runningLabel", "pausedLabel", "hideTargetsLabel",
                                    "showTargetsLabel", "tapCountLabel", "readyLabel",
                                    "overlayPermissionLostLabel", "enableAccessibilityFirstLabel",
                                    "activeTargetRequiredLabel", "startSessionFirstLabel",
                                    "cannotStartLabel", "closeFloatingControlsLabel"
                                ).forEach { key ->
                                    putExtra(key, arguments[key] as? String)
                                }
                            }
                            startService(intent)
                            result.success(null)
                        } catch (error: IllegalArgumentException) {
                            result.error("INVALID_OVERLAY_CONFIGURATION", error.message, null)
                        } catch (error: SecurityException) {
                            result.error("OVERLAY_START_FAILED", error.message, null)
                        } catch (error: IllegalStateException) {
                            result.error("OVERLAY_START_FAILED", error.message, null)
                        }
                    }
                    "stopOverlay" -> {
                        stopService(Intent(this, OverlayControlService::class.java))
                        result.success(null)
                    }
                    "loadPreferences" -> {
                        val values = getSharedPreferences(
                            "auto_tapper_2",
                            MODE_PRIVATE
                        ).all
                        result.success(values)
                    }
                    "savePreferences" -> {
                        val values = call.arguments as? Map<*, *>
                        if (values == null) {
                            result.error("INVALID_PREFERENCES", "Missing preference values.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val editor = getSharedPreferences(
                                "auto_tapper_2",
                                MODE_PRIVATE
                            ).edit()
                            values.forEach { (rawKey, value) ->
                                val key = rawKey as? String
                                    ?: throw IllegalArgumentException("Invalid preference key.")
                                when (value) {
                                    is String -> editor.putString(key, value)
                                    is Int -> editor.putInt(key, value)
                                    is Long -> editor.putLong(key, value)
                                    is Boolean -> editor.putBoolean(key, value)
                                    else -> throw IllegalArgumentException("Invalid value for $key.")
                                }
                            }
                            editor.apply()
                            result.success(null)
                        } catch (error: IllegalArgumentException) {
                            result.error("INVALID_PREFERENCES", error.message, null)
                        }
                    }
                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(null)
                    }
                    "start" -> {
                        val service = AutoTapAccessibilityService.instance
                        if (service == null) {
                            result.error("SERVICE_UNAVAILABLE", "Accessibility service is not connected.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val arguments = call.arguments as? Map<*, *>
                                ?: throw IllegalArgumentException("Missing tap configuration.")
                            val interval = (arguments["intervalMs"] as? Number)?.toLong()
                                ?: throw IllegalArgumentException("Missing interval.")
                            val repetitions = (arguments["repetitions"] as? Number)?.toInt() ?: 0
                            val durationSeconds =
                                (arguments["durationSeconds"] as? Number)?.toInt() ?: 0
                            val sequencePause =
                                (arguments["pauseBetweenSequencesMs"] as? Number)?.toLong() ?: 0L
                            val values = arguments["points"] as? List<*>
                                ?: throw IllegalArgumentException("Missing tap points.")
                            val points = values.map { value ->
                                val point = value as? Map<*, *>
                                    ?: throw IllegalArgumentException("Invalid tap point.")
                                TapPoint(
                                    (point["x"] as? Number)?.toFloat()
                                        ?: throw IllegalArgumentException("Invalid X coordinate."),
                                    (point["y"] as? Number)?.toFloat()
                                        ?: throw IllegalArgumentException("Invalid Y coordinate.")
                                )
                            }
                            result.success(
                                service.startTapping(
                                    points,
                                    interval,
                                    repetitions,
                                    durationSeconds,
                                    sequencePause
                                )
                            )
                        } catch (error: IllegalArgumentException) {
                            result.error("INVALID_CONFIGURATION", error.message, null)
                        } catch (error: IllegalStateException) {
                            result.error("START_FAILED", error.message, null)
                        }
                    }
                    "stop" -> {
                        AutoTapAccessibilityService.instance?.stopTapping()
                        result.success(null)
                    }
                    "setPaused" -> {
                        val paused = call.argument<Boolean>("paused") ?: false
                        val service = AutoTapAccessibilityService.instance
                        if (service == null) {
                            result.error("SERVICE_UNAVAILABLE", "Accessibility service is not connected.", null)
                        } else {
                            try {
                                service.setPaused(paused)
                                result.success(null)
                            } catch (error: IllegalStateException) {
                                result.error("NO_ACTIVE_SESSION", error.message, null)
                            }
                        }
                    }
                    "getTapCount" -> result.success(AutoTapAccessibilityService.totalTapCount)
                    "getStatistics" -> {
                        val service = AutoTapAccessibilityService.instance
                        val prefs = getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
                        result.success(
                            service?.statistics() ?: mapOf(
                                "totalTaps" to prefs.getInt("tapCount", 0).toLong(),
                                "sessionTaps" to prefs.getInt("lastSessionTaps", 0).toLong(),
                                "sessions" to prefs.getInt("sessionCount", 0).toLong(),
                                "durationMs" to prefs.getLong("lastSessionDurationMs", 0L)
                            )
                        )
                    }
                    "isRunning" -> result.success(
                        AutoTapAccessibilityService.instance?.isTapping ?: false
                    )
                    "isPaused" -> result.success(
                        AutoTapAccessibilityService.instance?.isPaused ?: false
                    )
                    "resetTapCount" -> {
                        AutoTapAccessibilityService.resetTapCount(this)
                        result.success(null)
                    }
                    "clearPreferences" -> {
                        AutoTapAccessibilityService.clearStatistics(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isServiceEnabled(): Boolean {
        val expected = ComponentName(this, AutoTapAccessibilityService::class.java).flattenToString()
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabled)
        while (splitter.hasNext()) {
            if (splitter.next().equals(expected, ignoreCase = true)) return true
        }
        return false
    }

    override fun onDestroy() {
        if (current === this) {
            current = null
            methodChannel = null
        }
        super.onDestroy()
    }
}
