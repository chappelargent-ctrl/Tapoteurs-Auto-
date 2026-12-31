package com.autotapper.two

import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import org.json.JSONArray
import kotlin.math.roundToInt

class OverlayControlService : Service() {
    companion object {
        @Volatile
        var instance: OverlayControlService? = null
            private set
    }

    private data class Target(
        val sourceIndex: Int,
        val engineIndex: Int,
        var x: Int,
        var y: Int,
        val view: TextView,
        val params: WindowManager.LayoutParams
    )

    private val handler = Handler(Looper.getMainLooper())
    private lateinit var windowManager: WindowManager
    private val targets = mutableListOf<Target>()
    private var controlBar: View? = null
    private var statusText: TextView? = null
    private var visible = true
    private var pointSizePx = 0
    private var pointAlpha = 0.85f
    private var intervalMs = 500L
    private var repetitions = 0
    private var durationSeconds = 0
    private var sequencePauseMs = 0L
    private var runningLabel = "Running"
    private var pausedLabel = "Paused"
    private var readyLabel = "Ready"
    private var overlayPermissionLostLabel = "Overlay permission is no longer available."
    private var enableAccessibilityFirstLabel =
        "Enable the accessibility service in Android settings first."
    private var activeTargetRequiredLabel = "Add at least one active target."
    private var startSessionFirstLabel = "Start a tapping session first."
    private var cannotStartLabel = "The tapping session could not be started."
    private var closeFloatingControlsLabel = "Close floating controls"
    private var lastReportedRunning: Boolean? = null
    private var lastReportedPaused: Boolean? = null
    private var pointsJson = "[]"
    private var mode = "single"
    private var startLabel = "Start"
    private var pauseLabel = "Pause"
    private var resumeLabel = "Resume"
    private var stopLabel = "Stop"
    private var hideTargetsLabel = "Hide targets"
    private var showTargetsLabel = "Show targets"
    private var tapCountLabel = "Taps"

    private val statusUpdater = object : Runnable {
        override fun run() {
            updateStatus()
            handler.postDelayed(this, 1000L)
        }
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        pointSizePx = (48 * resources.displayMetrics.density).roundToInt()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!Settings.canDrawOverlays(this)) {
            Toast.makeText(this, overlayPermissionLostLabel, Toast.LENGTH_SHORT).show()
            stopSelf()
            return START_NOT_STICKY
        }
        try {
            readConfiguration(intent)
            ensureControlBar()
            replaceTargets()
            handler.removeCallbacks(statusUpdater)
            handler.post(statusUpdater)
        } catch (error: RuntimeException) {
            Toast.makeText(this, error.message ?: "Could not show floating controls.", Toast.LENGTH_LONG).show()
            stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun readConfiguration(intent: Intent?) {
        requireNotNull(intent) { "Missing overlay configuration." }
        intervalMs = intent.getLongExtra("intervalMs", 500L)
        repetitions = intent.getIntExtra("repetitions", 0)
        durationSeconds = intent.getIntExtra("durationSeconds", 0)
        sequencePauseMs = intent.getLongExtra("sequencePauseMs", 0L)
        pointAlpha = intent.getFloatExtra("pointAlpha", 0.85f).coerceIn(0.15f, 1f)
        pointsJson = intent.getStringExtra("pointsJson") ?: "[]"
        mode = intent.getStringExtra("mode") ?: "single"
        startLabel = intent.getStringExtra("startLabel") ?: startLabel
        pauseLabel = intent.getStringExtra("pauseLabel") ?: pauseLabel
        resumeLabel = intent.getStringExtra("resumeLabel") ?: resumeLabel
        stopLabel = intent.getStringExtra("stopLabel") ?: stopLabel
        runningLabel = intent.getStringExtra("runningLabel") ?: runningLabel
        pausedLabel = intent.getStringExtra("pausedLabel") ?: pausedLabel
        readyLabel = intent.getStringExtra("readyLabel") ?: readyLabel
        overlayPermissionLostLabel =
            intent.getStringExtra("overlayPermissionLostLabel") ?: overlayPermissionLostLabel
        enableAccessibilityFirstLabel =
            intent.getStringExtra("enableAccessibilityFirstLabel") ?: enableAccessibilityFirstLabel
        activeTargetRequiredLabel =
            intent.getStringExtra("activeTargetRequiredLabel") ?: activeTargetRequiredLabel
        startSessionFirstLabel =
            intent.getStringExtra("startSessionFirstLabel") ?: startSessionFirstLabel
        cannotStartLabel = intent.getStringExtra("cannotStartLabel") ?: cannotStartLabel
        closeFloatingControlsLabel =
            intent.getStringExtra("closeFloatingControlsLabel") ?: closeFloatingControlsLabel
        hideTargetsLabel = intent.getStringExtra("hideTargetsLabel") ?: hideTargetsLabel
        showTargetsLabel = intent.getStringExtra("showTargetsLabel") ?: showTargetsLabel
        tapCountLabel = intent.getStringExtra("tapCountLabel") ?: tapCountLabel
    }

    private fun ensureControlBar() {
        if (controlBar != null) {
            findButtons(controlBar!!).let { buttons ->
                buttons.getOrNull(0)?.contentDescription = startLabel
                buttons.getOrNull(1)?.let {
                    val paused = AutoTapAccessibilityService.instance?.isPaused == true
                    it.contentDescription = if (paused) resumeLabel else pauseLabel
                    it.setImageResource(
                        if (paused) android.R.drawable.ic_media_play
                        else android.R.drawable.ic_media_pause
                    )
                }
                buttons.getOrNull(2)?.contentDescription = stopLabel
                buttons.getOrNull(3)?.contentDescription =
                    if (visible) hideTargetsLabel else showTargetsLabel
            }
            return
        }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(6), dp(4), dp(6), dp(4))
            background = roundedBackground(0xEE173B5E.toInt(), dp(12).toFloat())
        }
        val moveHandle = TextView(this).apply {
            text = "AUTO TAPPER"
            setTextColor(0xFFFFFFFF.toInt())
            textSize = 12f
            setPadding(dp(8), dp(10), dp(8), dp(10))
            setOnTouchListener(createMoveListener { view, x, y ->
                moveWindow(view, x, y)
            })
        }
        statusText = TextView(this).apply {
            setTextColor(0xFFFFFFFF.toInt())
            textSize = 10f
            setPadding(dp(5), 0, dp(5), 0)
            maxWidth = dp(90)
            ellipsize = android.text.TextUtils.TruncateAt.END
        }
        val start = button(android.R.drawable.ic_media_play, startLabel) { startTapping() }
        val pause = button(android.R.drawable.ic_media_pause, pauseLabel) { togglePause() }
        val stop = button(android.R.drawable.ic_media_stop, stopLabel) {
            AutoTapAccessibilityService.instance?.stopTapping()
            reportTapState(false, false)
        }
        val hide = button(android.R.drawable.ic_menu_view, hideTargetsLabel) {
            visible = !visible
            updateTargetVisibility()
            it.contentDescription = if (visible) hideTargetsLabel else showTargetsLabel
        }
        val close = button(
            android.R.drawable.ic_menu_close_clear_cancel,
            closeFloatingControlsLabel
        ) { stopSelf() }
        root.addView(moveHandle)
        root.addView(statusText)
        root.addView(start)
        root.addView(pause)
        root.addView(stop)
        root.addView(hide)
        root.addView(close)
        val params = overlayParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            Gravity.TOP or Gravity.START
        ).apply {
            x = dp(12)
            y = dp(72)
        }
        windowManager.addView(root, params)
        controlBar = root
    }

    private fun replaceTargets() {
        targets.forEach { target ->
            runCatching { windowManager.removeView(target.view) }
        }
        targets.clear()
        val data = JSONArray(pointsJson)
        var engineIndex = 0
        var firstActiveTargetAdded = false
        for (index in 0 until data.length()) {
            val item = data.getJSONObject(index)
            if (!item.optBoolean("enabled", true)) continue
            if (mode == "single" && firstActiveTargetAdded) continue
            firstActiveTargetAdded = true
            val requestedX = item.getInt("x")
            val requestedY = item.getInt("y")
            val maxWindowX =
                (resources.displayMetrics.widthPixels - pointSizePx).coerceAtLeast(0)
            val maxWindowY =
                (resources.displayMetrics.heightPixels - pointSizePx).coerceAtLeast(0)
            val windowX = (requestedX - pointSizePx / 2).coerceIn(0, maxWindowX)
            val windowY = (requestedY - pointSizePx / 2).coerceIn(0, maxWindowY)
            val x = windowX + pointSizePx / 2
            val y = windowY + pointSizePx / 2
            val activeEngineIndex = engineIndex
            val targetView = TextView(this).apply {
                text = (index + 1).toString()
                textSize = 14f
                gravity = Gravity.CENTER
                setTextColor(0xFFFFFFFF.toInt())
                background = roundedBackground(
                    (pointAlpha * 255).roundToInt().shl(24) or 0x001687F8,
                    pointSizePx / 2f
                )
                setOnTouchListener(createTargetMoveListener(index, activeEngineIndex))
            }
            val params = overlayParams(pointSizePx, pointSizePx, Gravity.TOP or Gravity.START).apply {
                this.x = windowX
                this.y = windowY
            }
            windowManager.addView(targetView, params)
            targets += Target(index, engineIndex, x, y, targetView, params)
            AutoTapAccessibilityService.instance?.updateTapPoint(engineIndex, x, y)
            if (x != requestedX || y != requestedY) {
                MainActivity.notifyOverlayPointChanged(index, x, y)
            }
            engineIndex += 1
        }
        updateTargetVisibility()
    }

    private fun createTargetMoveListener(sourceIndex: Int, engineIndex: Int) =
        createMoveListener { view, x, y ->
            val maxX = (resources.displayMetrics.widthPixels - pointSizePx).coerceAtLeast(0)
            val maxY = (resources.displayMetrics.heightPixels - pointSizePx).coerceAtLeast(0)
            moveWindow(view, x.coerceIn(0, maxX), y.coerceIn(0, maxY))
            val target = targets.firstOrNull { it.sourceIndex == sourceIndex } ?: return@createMoveListener
            target.x = (target.params.x + pointSizePx / 2).coerceAtLeast(0)
            target.y = (target.params.y + pointSizePx / 2).coerceAtLeast(0)
            AutoTapAccessibilityService.instance?.updateTapPoint(engineIndex, target.x, target.y)
            MainActivity.notifyOverlayPointChanged(sourceIndex, target.x, target.y)
        }

    private fun createMoveListener(onRelease: (View, Int, Int) -> Unit): View.OnTouchListener {
        var downRawX = 0f
        var downRawY = 0f
        var startX = 0
        var startY = 0
        return View.OnTouchListener { view, event ->
            val params = view.layoutParams as? WindowManager.LayoutParams
                ?: return@OnTouchListener false
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    downRawX = event.rawX
                    downRawY = event.rawY
                    startX = params.x
                    startY = params.y
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    params.x = startX + (event.rawX - downRawX).roundToInt()
                    params.y = startY + (event.rawY - downRawY).roundToInt()
                    windowManager.updateViewLayout(view, params)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    onRelease(view, params.x, params.y)
                    true
                }
                else -> true
            }
        }
    }

    private fun moveWindow(view: View, x: Int, y: Int) {
        val params = view.layoutParams as WindowManager.LayoutParams
        params.x = x
        params.y = y
        windowManager.updateViewLayout(view, params)
    }

    private fun startTapping() {
        val accessibility = AutoTapAccessibilityService.instance
        if (accessibility == null) {
            Toast.makeText(this, enableAccessibilityFirstLabel, Toast.LENGTH_LONG).show()
            return
        }
        val activeTargets = targets.sortedBy { it.engineIndex }
        if (activeTargets.isEmpty()) {
            Toast.makeText(this, activeTargetRequiredLabel, Toast.LENGTH_SHORT).show()
            return
        }
        try {
            accessibility.startTapping(
                activeTargets.map { TapPoint(it.x.toFloat(), it.y.toFloat()) },
                intervalMs,
                repetitions,
                durationSeconds,
                sequencePauseMs
            )
            reportTapState(true, false)
        } catch (error: IllegalArgumentException) {
            Toast.makeText(this, cannotStartLabel, Toast.LENGTH_LONG).show()
        } catch (error: IllegalStateException) {
            Toast.makeText(this, cannotStartLabel, Toast.LENGTH_LONG).show()
        }
    }

    private fun togglePause() {
        val accessibility = AutoTapAccessibilityService.instance ?: return
        if (!accessibility.isTapping) {
            Toast.makeText(this, startSessionFirstLabel, Toast.LENGTH_SHORT).show()
            return
        }
        val paused = !accessibility.isPaused
        accessibility.setPaused(paused)
        reportTapState(true, paused)
        controlBar?.let { bar ->
            findButtons(bar).getOrNull(1)?.let {
                it.contentDescription = if (paused) resumeLabel else pauseLabel
                it.setImageResource(
                    if (paused) android.R.drawable.ic_media_play
                    else android.R.drawable.ic_media_pause
                )
            }
        }
    }

    private fun findButtons(view: View): List<ImageButton> {
        if (view !is LinearLayout) return emptyList()
        return (0 until view.childCount).mapNotNull { view.getChildAt(it) as? ImageButton }
    }

    private fun updateStatus() {
        val service = AutoTapAccessibilityService.instance
        val running = service?.isTapping == true
        val paused = running && service?.isPaused == true
        reportTapState(running, paused)
        val status = when {
            !running -> readyLabel
            paused -> pausedLabel
            else -> runningLabel
        }
        val count = service?.statistics()?.get("totalTaps") ?: 0L
        statusText?.text = "$tapCountLabel: $count · $status"
        controlBar?.let { bar ->
            findButtons(bar).getOrNull(1)?.let {
                val paused = service?.isPaused == true
                it.contentDescription = if (paused) resumeLabel else pauseLabel
                it.setImageResource(
                    if (paused) android.R.drawable.ic_media_play
                    else android.R.drawable.ic_media_pause
                )
            }

            private fun reportTapState(running: Boolean, paused: Boolean) {
                if (lastReportedRunning == running && lastReportedPaused == paused) return
                lastReportedRunning = running
                lastReportedPaused = paused
                MainActivity.notifyTapStateChanged(running, paused)
            }
        }
    }

    private fun updateTargetVisibility() {
        targets.forEach { it.view.visibility = if (visible) View.VISIBLE else View.GONE }
    }

    private fun button(icon: Int, description: String, onClick: (ImageButton) -> Unit) =
        ImageButton(this).apply {
            setImageResource(icon)
            contentDescription = description
            setColorFilter(Color.WHITE)
            setBackgroundColor(0x00000000)
            scaleType = android.widget.ImageView.ScaleType.CENTER_INSIDE
            layoutParams = LinearLayout.LayoutParams(dp(36), dp(40))
            setPadding(dp(5), dp(5), dp(5), dp(5))
            setOnClickListener { onClick(this) }
        }

    private fun overlayParams(width: Int, height: Int, gravity: Int) =
        WindowManager.LayoutParams(
            width,
            height,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT
        ).apply {
            this.gravity = gravity
        }

    private fun roundedBackground(color: Int, radius: Float) =
        GradientDrawable().apply {
            setColor(color)
            cornerRadius = radius
        }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).roundToInt()

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        AutoTapAccessibilityService.instance?.stopTapping()
        reportTapState(false, false)
        targets.forEach { runCatching { windowManager.removeView(it.view) } }
        controlBar?.let { runCatching { windowManager.removeView(it) } }
        targets.clear()
        controlBar = null
        if (instance === this) instance = null
        MainActivity.notifyOverlayStopped()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
