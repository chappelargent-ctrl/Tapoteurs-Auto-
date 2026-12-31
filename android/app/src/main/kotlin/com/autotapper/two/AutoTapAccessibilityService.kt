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

        fun resetTapCount(context: android.content.Context) {
            totalTapCount = 0
            context.getSharedPreferences("auto_tapper_2", android.content.Context.MODE_PRIVATE)
                .edit()
                .putInt("tapCount", 0)
                .apply()
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var points: List<TapPoint> = emptyList()
    private var intervalMs = 500L
    private var pointIndex = 0
    private var running = false
    private var paused = false
    private var gestureInFlight = false
    private var sessionStartCount = 0
    private var generation = 0

    val isTapping: Boolean
        get() = running

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        totalTapCount = getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
            .getInt("tapCount", totalTapCount)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() {
        stopTapping()
    }

    fun startTapping(newPoints: List<TapPoint>, interval: Long): Int {
        check(instance === this) { "Accessibility service is not connected." }
        check(!running) { "A tapping session is already running." }
        require(newPoints.isNotEmpty()) { "At least one active point is required." }
        require(interval in 50L..2000L) { "Interval must be between 50 and 2000 ms." }
        require(newPoints.all { it.x >= 0f && it.y >= 0f }) { "Coordinates cannot be negative." }
        val display = resources.displayMetrics
        require(newPoints.all { it.x < display.widthPixels && it.y < display.heightPixels }) {
            "Tap coordinates must be within the current screen."
        }

        points = newPoints
        intervalMs = interval
        pointIndex = 0
        paused = false
        running = true
        gestureInFlight = false
        sessionStartCount = totalTapCount
        generation += 1
        handler.post { dispatchNext(generation) }
        return sessionStartCount
    }

    fun setPaused(value: Boolean) {
        check(running) { "No tapping session is running." }
        paused = value
        if (!paused && !gestureInFlight) handler.post { dispatchNext(generation) }
    }

    fun stopTapping() {
        running = false
        paused = false
        gestureInFlight = false
        generation += 1
        handler.removeCallbacksAndMessages(null)
    }

    private fun dispatchNext(expectedGeneration: Int) {
        if (!running || paused || gestureInFlight || expectedGeneration != generation) return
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
                getSharedPreferences("auto_tapper_2", MODE_PRIVATE)
                    .edit()
                    .putInt("tapCount", totalTapCount)
                    .apply()
                pointIndex = (pointIndex + 1) % points.size
                gestureInFlight = false
                if (!paused) handler.postDelayed({ dispatchNext(expectedGeneration) }, intervalMs)
            }

            override fun onCancelled(gestureDescription: GestureDescription?) {
                if (expectedGeneration == generation) stopTapping()
            }
        }, handler)
        if (!accepted && expectedGeneration == generation) stopTapping()
    }

    override fun onDestroy() {
        stopTapping()
        if (instance === this) instance = null
        super.onDestroy()
    }
}
