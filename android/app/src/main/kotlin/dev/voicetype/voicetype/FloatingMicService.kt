package dev.voicetype.voicetype

import android.Manifest
import android.app.ForegroundServiceStartNotAllowedException
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowInsets
import android.view.WindowManager
import android.widget.ImageView
import android.widget.Toast
import androidx.core.content.ContextCompat
import kotlin.math.abs

/**
 * Single system-wide draggable floating mic bubble over other apps.
 *
 * Calls [TinyAsrEngineManager] directly so real offline voice-to-text works
 * over WhatsApp, Chrome, Notes, etc. even when MainActivity is closed!
 */
class FloatingMicService : Service(), TinyAsrEngineManager.Listener {

    private lateinit var windowManager: WindowManager
    private var bubbleView: ImageView? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var isAttached = false
    private var isRecording = false
    private var stopping = false
    private var snapToEdge = true
    private var activeLanguage = "en"
    private var currentSizeDp = 58f
    private var currentOpacity = 0.94f

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        activeService = java.lang.ref.WeakReference(this)
        stopping = false
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
        TinyAsrEngineManager.addListener(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || stopping) {
            isRunning = false
            stopSelf()
            return START_NOT_STICKY
        }

        when (intent.action) {
            ACTION_STOP -> {
                stopping = true
                isRunning = false
                TinyAsrEngineManager.stop()
                MainActivity.emitOverlayEvent(mapOf("event" to "hidden"))
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_UPDATE_CONFIG -> {
                currentSizeDp = intent.getFloatExtra(EXTRA_SIZE_DP, currentSizeDp).coerceIn(46f, 84f)
                currentOpacity = intent.getFloatExtra(EXTRA_OPACITY, currentOpacity).coerceIn(0.55f, 1.0f)
                snapToEdge = intent.getBooleanExtra(EXTRA_SNAP_TO_EDGE, snapToEdge)
                activeLanguage = intent.getStringExtra(EXTRA_LANGUAGE) ?: activeLanguage
                if (isAttached) {
                    updateBubbleLayout()
                    updateNotification()
                }
                return START_NOT_STICKY
            }
        }

        if (!Settings.canDrawOverlays(this)) {
            isRunning = false
            MainActivity.emitOverlayEvent(
                mapOf("event" to "error", "message" to "Display over other apps permission revoked."),
            )
            stopSelf()
            return START_NOT_STICKY
        }

        currentSizeDp = intent.getFloatExtra(EXTRA_SIZE_DP, 58f).coerceIn(46f, 84f)
        currentOpacity = intent.getFloatExtra(EXTRA_OPACITY, 0.94f).coerceIn(0.55f, 1.0f)
        snapToEdge = intent.getBooleanExtra(EXTRA_SNAP_TO_EDGE, true)
        activeLanguage = intent.getStringExtra(EXTRA_LANGUAGE) ?: "en"

        if (!promoteForeground(recording = TinyAsrEngineManager.isRecording())) {
            isRunning = false
            stopSelf()
            return START_NOT_STICKY
        }

        showOrUpdateBubble()
        return START_NOT_STICKY
    }

    private fun hasRecordAudio(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun promoteForeground(recording: Boolean): Boolean {
        val notification = buildNotification(recordingOverride = recording)
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                val fgsType = if (recording && hasRecordAudio()) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
                } else {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                }
                startForeground(NOTIFICATION_ID, notification, fgsType)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            true
        } catch (e: SecurityException) {
            MainActivity.emitOverlayEvent(
                mapOf("event" to "error", "message" to (e.message ?: "Foreground service denied.")),
            )
            false
        } catch (e: Exception) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                e is ForegroundServiceStartNotAllowedException
            ) {
                MainActivity.emitOverlayEvent(
                    mapOf("event" to "error", "message" to "Cannot start foreground service from background."),
                )
                false
            } else {
                throw e
            }
        }
    }

    private fun toggleRecordingFromBubble() {
        if (TinyAsrEngineManager.isRecording()) {
            TinyAsrEngineManager.stop()
            return
        }
        if (!hasRecordAudio()) {
            Toast.makeText(this, "Grant Microphone permission in VoiceType first.", Toast.LENGTH_SHORT).show()
            return
        }
        if (!promoteForeground(recording = true)) {
            return
        }
        val prefs = getSharedPreferences("voicetype_prefs", Context.MODE_PRIVATE)
        val packId = prefs.getString("active_pack_id", "en-ru-uk") ?: "en-ru-uk"
        val lang = prefs.getString("active_language", activeLanguage) ?: activeLanguage
        val beam = prefs.getInt("beam_width", 4)
        val lowCpu = prefs.getBoolean("low_cpu", false)
        val tinyPar = prefs.getBoolean("use_tinypar", true)
        val threads = prefs.getInt("cpu_threads", 2)
        val ctxHint = prefs.getString("context_biasing", null)
        val hinglish = prefs.getBoolean("hinglish_transliterate", false)

        val started = TinyAsrEngineManager.start(
            context = this,
            packId = packId,
            languageCode = lang,
            beamWidth = beam,
            lowCpu = lowCpu,
            useTinyPar = tinyPar,
            cpuThreads = threads,
            contextHint = ctxHint,
            commitToTarget = true,
            hinglishTransliterate = hinglish,
        )
        if (!started) {
            promoteForeground(recording = false)
        }
    }

    override fun onRecordingStateChanged(isRecording: Boolean, languageCode: String) {
        if (stopping) return
        this.isRecording = isRecording
        this.activeLanguage = languageCode
        promoteForeground(recording = isRecording)
        bubbleView?.let { updateBubbleVisual(it) }
        updateNotification()
    }

    override fun onEvents(jsonEvents: String, audioLevel: Float, languageCode: String) {
        // Forwarded directly to Flutter by TinyAsrEngineManager.
    }

    override fun onCommittedTextDelta(delta: String, languageCode: String) {
        // Committed directly to active VoiceTypeInputMethodService or copied on finish.
    }

    override fun onError(message: String) {
        if (stopping) return
        Toast.makeText(this, message, Toast.LENGTH_SHORT).show()
        isRecording = false
        promoteForeground(recording = false)
        bubbleView?.let { updateBubbleVisual(it) }
        updateNotification()
    }

    private fun showOrUpdateBubble() {
        if (!Settings.canDrawOverlays(this)) return
        if (isAttached && bubbleView != null) {
            updateBubbleLayout()
            return
        }

        val density = resources.displayMetrics.density
        val sizePx = (currentSizeDp * density).toInt()
        val marginPx = (12 * density).toInt()

        val view = object : ImageView(this) {
            override fun performClick(): Boolean {
                super.performClick()
                performHapticFeedback(android.view.HapticFeedbackConstants.CONTEXT_CLICK)
                toggleRecordingFromBubble()
                return true
            }
        }.apply {
            visibility = if (visibleActivities > 0) View.GONE else View.VISIBLE
            setImageResource(android.R.drawable.ic_btn_speak_now)
            setColorFilter(Color.WHITE)
            alpha = currentOpacity
            val pad = (sizePx * 0.24f).toInt()
            setPadding(pad, pad, pad, pad)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor(if (isRecording) "#E6482E" else "#121210"))
                setStroke((1.5f * density).toInt(), Color.parseColor(if (isRecording) "#FBECE9" else "#3A3934"))
            }
            elevation = 12 * density
            contentDescription = bubbleContentDescription()
        }

        val params = WindowManager.LayoutParams(
            sizePx,
            sizePx,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = screenBounds().width - sizePx - marginPx
            y = (screenBounds().height * 0.45f).toInt()
        }

        clampParams(params)
        attachTouchHandler(view, params)
        try {
            windowManager.addView(view, params)
            bubbleView = view
            layoutParams = params
            isAttached = true
        } catch (e: Exception) {
            isAttached = false
            isRunning = false
            bubbleView = null
            MainActivity.emitOverlayEvent(
                mapOf("event" to "error", "message" to (e.message ?: "Failed to attach overlay view.")),
            )
            stopSelf()
        }
    }

    private fun updateBubbleLayout() {
        val view = bubbleView ?: return
        val params = layoutParams ?: return
        val density = resources.displayMetrics.density
        val sizePx = (currentSizeDp * density).toInt()
        val pad = (sizePx * 0.24f).toInt()

        view.alpha = currentOpacity
        view.setPadding(pad, pad, pad, pad)
        updateBubbleVisual(view)

        params.width = sizePx
        params.height = sizePx
        clampParams(params)
        safeUpdateLayout(view, params)
    }

    private fun attachTouchHandler(view: View, params: WindowManager.LayoutParams) {
        val touchSlop = ViewConfiguration.get(this).scaledTouchSlop
        val density = resources.displayMetrics.density
        val marginPx = (12 * density).toInt()

        var initialX = 0
        var initialY = 0
        var touchX = 0f
        var touchY = 0f
        var moved = false

        view.setOnTouchListener { v, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    initialX = params.x
                    initialY = params.y
                    touchX = event.rawX
                    touchY = event.rawY
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - touchX).toInt()
                    val dy = (event.rawY - touchY).toInt()
                    if (!moved && (abs(dx) > touchSlop || abs(dy) > touchSlop)) {
                        moved = true
                    }
                    if (moved) {
                        params.x = initialX + dx
                        params.y = initialY + dy
                        clampParams(params)
                        safeUpdateLayout(v, params)
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) {
                        v.performClick()
                    } else if (snapToEdge) {
                        val width = screenBounds().width
                        params.x = if (params.x + params.width / 2 < width / 2) {
                            marginPx
                        } else {
                            (width - params.width - marginPx).coerceAtLeast(marginPx)
                        }
                        v.performHapticFeedback(android.view.HapticFeedbackConstants.CLOCK_TICK)
                        clampParams(params)
                        safeUpdateLayout(v, params)
                    }
                    true
                }
                MotionEvent.ACTION_CANCEL -> {
                    moved = false
                    clampParams(params)
                    safeUpdateLayout(v, params)
                    true
                }
                else -> false
            }
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        val view = bubbleView ?: return
        val params = layoutParams ?: return
        clampParams(params)
        safeUpdateLayout(view, params)
    }

    private data class SafeBounds(
        val left: Int,
        val top: Int,
        val right: Int,
        val bottom: Int,
    ) {
        val width: Int get() = (right - left).coerceAtLeast(0)
        val height: Int get() = (bottom - top).coerceAtLeast(0)
    }

    private fun screenBounds(): SafeBounds {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val metrics = windowManager.currentWindowMetrics
            val insets = metrics.windowInsets.getInsetsIgnoringVisibility(
                WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
            )
            SafeBounds(
                left = insets.left,
                top = insets.top,
                right = metrics.bounds.width() - insets.right,
                bottom = metrics.bounds.height() - insets.bottom,
            )
        } else {
            val dm = resources.displayMetrics
            SafeBounds(0, (24 * dm.density).toInt(), dm.widthPixels, dm.heightPixels)
        }
    }

    private fun clampParams(params: WindowManager.LayoutParams) {
        val density = resources.displayMetrics.density
        val marginPx = (8 * density).toInt()
        val bounds = screenBounds()
        val minX = bounds.left + marginPx
        val minY = bounds.top + marginPx
        val maxX = (bounds.right - params.width - marginPx).coerceAtLeast(minX)
        val maxY = (bounds.bottom - params.height - marginPx).coerceAtLeast(minY)
        params.x = params.x.coerceIn(minX, maxX)
        params.y = params.y.coerceIn(minY, maxY)
    }

    private fun safeUpdateLayout(view: View, params: WindowManager.LayoutParams) {
        if (!isAttached) return
        try {
            windowManager.updateViewLayout(view, params)
        } catch (_: IllegalArgumentException) {
            isAttached = false
        } catch (_: SecurityException) {
            isAttached = false
        } catch (_: WindowManager.BadTokenException) {
            isAttached = false
        }
    }

    private fun updateBubbleVisual(view: ImageView) {
        val density = resources.displayMetrics.density
        val color = if (isRecording) "#E6482E" else "#121210"
        val stroke = if (isRecording) "#FBECE9" else "#3A3934"
        (view.background as? GradientDrawable)?.apply {
            setColor(Color.parseColor(color))
            setStroke((1.5f * density).toInt(), Color.parseColor(stroke))
        }
        view.contentDescription = bubbleContentDescription()
    }

    private fun bubbleContentDescription(): String {
        return if (isRecording) {
            "VoiceType recording ($activeLanguage). Tap to stop."
        } else {
            "VoiceType floating mic ($activeLanguage). Tap to dictate."
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "VoiceType Floating Button",
                NotificationManager.IMPORTANCE_LOW,
            )
            getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
        }
    }

    private fun updateNotification() {
        getSystemService(NotificationManager::class.java)
            ?.notify(NOTIFICATION_ID, buildNotification(recordingOverride = isRecording))
    }

    private fun buildNotification(recordingOverride: Boolean): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stopIntent = Intent(this, FloatingMicService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val title = if (recordingOverride) {
            "VoiceType listening ($activeLanguage)"
        } else {
            "VoiceType ready offline"
        }
        val text = if (recordingOverride) {
            "Speak now — tap bubble to finish"
        } else {
            "Tap the floating button to dictate ($activeLanguage)"
        }

        return builder
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(openPending)
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setOngoing(true)
            .addAction(
                Notification.Action.Builder(null, "Hide", stopPending).build(),
            )
            .build()
    }

    override fun onDestroy() {
        isRunning = false
        if (activeService?.get() === this) activeService = null
        TinyAsrEngineManager.removeListener(this)
        if (isAttached) {
            bubbleView?.let {
                try {
                    windowManager.removeView(it)
                } catch (_: IllegalArgumentException) {
                    // Already detached by system.
                }
            }
        }
        isAttached = false
        bubbleView = null
        layoutParams = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        // Both activity lifecycle and window changes run on Android's main thread.
        // Hiding the view keeps its position, service and active audio session intact.
        private var activeService: java.lang.ref.WeakReference<FloatingMicService>? = null
        private var visibleActivities = 0

        fun setVoiceTypeVisible(visible: Boolean) {
            visibleActivities = if (visible) visibleActivities + 1 else (visibleActivities - 1).coerceAtLeast(0)
            activeService?.get()?.bubbleView?.visibility =
                if (visibleActivities > 0) View.GONE else View.VISIBLE
        }

        @Volatile
        var isRunning: Boolean = false
            private set

        const val CHANNEL_ID = "voicetype_overlay_channel"
        const val NOTIFICATION_ID = 4042

        const val ACTION_START = "dev.voicetype.voicetype.ACTION_START"
        const val ACTION_STOP = "dev.voicetype.voicetype.ACTION_STOP"
        const val ACTION_UPDATE_CONFIG = "dev.voicetype.voicetype.ACTION_UPDATE_CONFIG"

        const val EXTRA_SIZE_DP = "sizeDp"
        const val EXTRA_OPACITY = "opacity"
        const val EXTRA_SNAP_TO_EDGE = "snapToEdge"
        const val EXTRA_LANGUAGE = "languageCode"
    }
}
