package dev.voicetype.voicetype

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.ImageView
import kotlin.math.abs

/**
 * Foreground service drawing the draggable floating Extension Flow Button over
 * other apps. Tapping the bubble toggles dictation and notifies Flutter via
 * [MainActivity.emitOverlayEvent].
 */
class FloatingMicService : Service() {

    private lateinit var windowManager: WindowManager
    private var bubbleView: ImageView? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var isRecording = false
    private var snapToEdge = true
    private var activeLanguage = "en"

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val sizeDp = intent?.getFloatExtra(EXTRA_SIZE_DP, 58f) ?: 58f
        val opacity = intent?.getFloatExtra(EXTRA_OPACITY, 0.94f) ?: 0.94f
        snapToEdge = intent?.getBooleanExtra(EXTRA_SNAP_TO_EDGE, true) ?: true
        activeLanguage = intent?.getStringExtra(EXTRA_LANGUAGE) ?: "en"

        startForeground(NOTIFICATION_ID, buildNotification())
        showOrUpdateBubble(sizeDp, opacity)
        return START_STICKY
    }

    private fun showOrUpdateBubble(sizeDp: Float, opacity: Float) {
        val density = resources.displayMetrics.density
        val sizePx = (sizeDp * density).toInt().coerceIn(96, 260)

        if (bubbleView != null) {
            bubbleView?.alpha = opacity
            layoutParams?.apply {
                width = sizePx
                height = sizePx
                windowManager.updateViewLayout(bubbleView, this)
            }
            return
        }

        val view = ImageView(this).apply {
            setImageResource(android.R.drawable.ic_btn_speak_now)
            setColorFilter(Color.WHITE)
            alpha = opacity
            val pad = (sizePx * 0.24f).toInt()
            setPadding(pad, pad, pad, pad)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#0D9488"))
                setStroke((2 * density).toInt(), Color.parseColor("#99F6E4"))
            }
            elevation = 12 * density
            contentDescription = "VoiceType Floating Mic ($activeLanguage)"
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
            x = resources.displayMetrics.widthPixels - sizePx - 24
            y = (resources.displayMetrics.heightPixels * 0.45f).toInt()
        }

        attachTouchHandler(view, params)
        windowManager.addView(view, params)
        bubbleView = view
        layoutParams = params
    }

    private fun attachTouchHandler(view: View, params: WindowManager.LayoutParams) {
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
                    if (abs(dx) > 10 || abs(dy) > 10) moved = true
                    params.x = initialX + dx
                    params.y = initialY + dy
                    windowManager.updateViewLayout(v, params)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) {
                        isRecording = !isRecording
                        updateBubbleVisual(view as ImageView)
                        MainActivity.emitOverlayEvent(
                            mapOf(
                                "event" to if (isRecording) "start" else "stop",
                                "language" to activeLanguage,
                            ),
                        )
                    } else if (snapToEdge) {
                        val screenWidth = resources.displayMetrics.widthPixels
                        params.x = if (params.x + params.width / 2 < screenWidth / 2) {
                            16
                        } else {
                            screenWidth - params.width - 16
                        }
                        windowManager.updateViewLayout(v, params)
                    }
                    true
                }
                else -> false
            }
        }
    }

    private fun updateBubbleVisual(view: ImageView) {
        val color = if (isRecording) "#E11D48" else "#0D9488"
        (view.background as? GradientDrawable)?.setColor(Color.parseColor(color))
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "VoiceType Floating Button",
                NotificationManager.IMPORTANCE_LOW,
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("VoiceType ready offline")
            .setContentText("Tap the floating mic button to dictate ($activeLanguage)")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setOngoing(true)
            .build()
    }

    override fun onDestroy() {
        bubbleView?.let { windowManager.removeView(it) }
        bubbleView = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        const val CHANNEL_ID = "voicetype_overlay_channel"
        const val NOTIFICATION_ID = 4042
        const val EXTRA_SIZE_DP = "sizeDp"
        const val EXTRA_OPACITY = "opacity"
        const val EXTRA_SNAP_TO_EDGE = "snapToEdge"
        const val EXTRA_LANGUAGE = "languageCode"
    }
}
