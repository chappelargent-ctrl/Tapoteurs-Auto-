package com.autotapper.two

import android.content.ComponentName
import android.content.Intent
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "auto_tapper_2/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessibilityEnabled" -> result.success(isServiceEnabled())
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
        return splitter.asSequence().any { it.equals(expected, ignoreCase = true) }
    }
}
