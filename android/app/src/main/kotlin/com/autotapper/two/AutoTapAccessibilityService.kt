package com.autotapper.two

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent

data class TapPoint(val x: Float, val y: Float)

class AutoTapAccessibilityService : AccessibilityService() {
    companion object {
        @Volatile
        var instance: AutoTapAccessibilityService? = null
            private set

        @Volatile
        var totalTapCount: Int = 0
            private set

        @Volatile
        var sessionCount: Int = 0
            private set

        fun resetTapCount(context: android.content.Context) {
            totalTapCount = 0
            context.getSharedPreferences("auto_tapper_2", android.content.Context.MODE_PRIVATE)
                .edit()
                .putInt("tapCount", 0)
                .apply()
        }

        fun clearStatistics(context: android.content.Context) {
            instance?.stopTapping()
            totalTapCount = 0
            sessionCount = 0
            instance?.clearSessionStatistics()
            context.getSharedPreferences("auto_tapper_2", android.content.Context.MODE_PRIVATE)
                .edit()
                .clear()
                .apply()
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var points: List<TapPoint> = emptyList()
    private var intervalMs = 500L
    private var repetitionLimit = 0
    private var durationLimitMs = 0L
    private var sequencePauseMs = 0L
    private var pointIndex = 0
    private var completedSequences = 0
    private var running = false
    private var paused = false
    private var gestureInFlight = false
    private var sessionStartCount = 0
    private var sessionTapCount = 0
    private var lastSessionTapCount = 0
    private var sessionStartedAtMs = 0L
    private var lastSessionDurationMs = 0L
    private var lastCountPersistAtMs = 0L
    private var generation = 0

    val isTapping: Boolean
        get() = running
    val isPaused: Boolean
        get() = paused

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        totalTapCount = getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
            .getInt("tapCount", totalTapCount)
        sessionCount = getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
            .getInt("sessionCount", sessionCount)
        lastSessionTapCount = getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
            .getInt("lastSessionTaps", lastSessionTapCount)
        lastSessionDurationMs = getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
            .getLong("lastSessionDurationMs", lastSessionDurationMs)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() {
        stopTapping()
    }

    fun startTapping(
        newPoints: List<TapPoint>,
        interval: Long,
        repetitions: Int,
        durationSeconds: Int,
        sequencePause: Long
    ): Int {
        check(instance === this) { "Accessibility service is not connected." }
        check(!running) { "A tapping session is already running." }
        require(newPoints.isNotEmpty()) { "At least one active point is required." }
        require(interval in 50L..2000L) { "Interval must be between 50 and 2000 ms." }
        require(repetitions in 0..100000) { "Repetitions must be between 0 and 100000." }
        require(durationSeconds in 0..86400) { "Duration must be between 0 and 86400 seconds." }
        require(sequencePause in 0L..60000L) { "Sequence pause must be between 0 and 60000 ms." }
        require(newPoints.all { it.x >= 0f && it.y >= 0f }) { "Coordinates cannot be negative." }
        val display = resources.displayMetrics
        require(newPoints.all { it.x < display.widthPixels && it.y < display.heightPixels }) {
            "Tap coordinates must be within the current screen."
        }

        points = newPoints
        intervalMs = interval
        repetitionLimit = repetitions
        durationLimitMs = durationSeconds * 1000L
        sequencePauseMs = sequencePause
        pointIndex = 0
        completedSequences = 0
        paused = false
        running = true
        gestureInFlight = false
        sessionStartCount = totalTapCount
        sessionTapCount = 0
        sessionStartedAtMs = System.currentTimeMillis()
        lastSessionDurationMs = 0
        sessionCount += 1
        getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
            .edit()
            .putInt("sessionCount", sessionCount)
            .apply()
        generation += 1
        val runGeneration = generation
        if (durationLimitMs > 0) {
            handler.postDelayed({
                if (running && runGeneration == generation) stopTapping()
            }, durationLimitMs)
        }
        SessionNotification.show(this, paused = false, tapCount = totalTapCount)
        handler.post { dispatchNext(runGeneration) }
        return sessionStartCount
    }

    fun setPaused(value: Boolean) {
        check(running) { "No tapping session is running." }
        paused = value
        SessionNotification.show(this, paused = paused, tapCount = totalTapCount)
        if (!paused && !gestureInFlight) handler.post { dispatchNext(generation) }
    }

    fun updateTapPoint(index: Int, x: Int, y: Int): Boolean {
        if (index !in points.indices) return false
        val display = resources.displayMetrics
        if (x !in 0 until display.widthPixels || y !in 0 until display.heightPixels) {
            return false
        }
        val updated = points.toMutableList()
        updated[index] = TapPoint(x.toFloat(), y.toFloat())
        points = updated
        return true
    }

    fun stopTapping() {
        if (running) {
            lastSessionDurationMs =
                (System.currentTimeMillis() - sessionStartedAtMs).coerceAtLeast(0)
            lastSessionTapCount = sessionTapCount
            persistTapCount()
            getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
                .edit()
                .putInt("lastSessionTaps", lastSessionTapCount)
                .putLong("lastSessionDurationMs", lastSessionDurationMs)
                .apply()
        }
        running = false
        paused = false
        gestureInFlight = false
        generation += 1
        handler.removeCallbacksAndMessages(null)
        SessionNotification.dismiss(this)
    }

    private fun dispatchNext(expectedGeneration: Int) {
        if (!running || paused || gestureInFlight || expectedGeneration != generation) return
        if (durationLimitMs > 0 &&
            System.currentTimeMillis() - sessionStartedAtMs >= durationLimitMs
        ) {
            stopTapping()
            return
        }
        val point = points[pointIndex]
        val path = Path().apply { moveTo(point.x, point.y) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 40))
            .build()
        gestureInFlight = true
        val accepted = dispatchGesture(gesture, object : GestureResultCallback() {
            override fun onCompleted(gestureDescription: GestureDescription?) {
                if (!running || expectedGeneration != generation) return
                totalTapCount += 1
                sessionTapCount += 1
                if (System.currentTimeMillis() - lastCountPersistAtMs >= 2000L) {
                    persistTapCount()
                }
                pointIndex += 1
                gestureInFlight = false
                var delay = intervalMs
                if (pointIndex == points.size) {
                    pointIndex = 0
                    completedSequences += 1
                    if (repetitionLimit > 0 && completedSequences >= repetitionLimit) {
                        stopTapping()
                        return
                    }
                    if (sequencePauseMs > 0) delay = sequencePauseMs
                }
                if (!paused) handler.postDelayed({ dispatchNext(expectedGeneration) }, delay)
            }

            override fun onCancelled(gestureDescription: GestureDescription?) {
                if (expectedGeneration == generation) stopTapping()
            }
        }, handler)
        if (!accepted && expectedGeneration == generation) stopTapping()
    }

    fun statistics(): Map<String, Long> = mapOf(
        "totalTaps" to totalTapCount.toLong(),
        "sessionTaps" to (if (running) sessionTapCount else lastSessionTapCount).toLong(),
        "sessions" to sessionCount.toLong(),
        "durationMs" to if (running) {
            (System.currentTimeMillis() - sessionStartedAtMs).coerceAtLeast(0)
        } else {
            lastSessionDurationMs
        }
    )

    private fun clearSessionStatistics() {
        sessionTapCount = 0
        lastSessionTapCount = 0
        sessionStartedAtMs = 0
        lastSessionDurationMs = 0
    }

    private fun persistTapCount() {
        getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
            .edit()
            .putInt("tapCount", totalTapCount)
            .apply()
        lastCountPersistAtMs = System.currentTimeMillis()
        if (running) SessionNotification.show(this, paused, totalTapCount)
    }

    override fun onDestroy() {
        stopTapping()
        if (instance === this) instance = null
        super.onDestroy()
    }
}
