package dev.voicetype.voicetype

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.inputmethodservice.InputMethodService
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.InputMethodManager
import android.widget.Button
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Play-Protect-safe Android Voice Keyboard (InputMethodService).
 *
 * Replaces `BIND_ACCESSIBILITY_SERVICE`:
 * - Zero Play Protect Enhanced Fraud Protection block when sideloading!
 * - Zero ugly Android Accessibility Shortcut button on the screen edge!
 * - Commits real TinyASR spoken text directly via `currentInputConnection.commitText(...)`.
 */
class VoiceTypeInputMethodService : InputMethodService(), TinyAsrEngineManager.Listener {

    private var statusText: TextView? = null
    private var micButton: ImageButton? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        TinyAsrEngineManager.addListener(this)
    }

    override fun onDestroy() {
        TinyAsrEngineManager.removeListener(this)
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    override fun onCreateInputView(): View {
        val density = resources.displayMetrics.density
        val pad = (12 * density).toInt()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.parseColor("#0E0E0D"))
            setPadding(pad, pad, pad, (18 * density).toInt())
        }

        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val langPrefs = getSharedPreferences("voicetype_prefs", Context.MODE_PRIVATE)
        val langCode = langPrefs.getString("active_language", "en") ?: "en"

        val badge = TextView(this).apply {
            text = langCode.uppercase()
            setTextColor(Color.parseColor("#F4F3EE"))
            textSize = 11f
            setPadding((10 * density).toInt(), (4 * density).toInt(), (10 * density).toInt(), (4 * density).toInt())
            background = GradientDrawable().apply {
                cornerRadius = 999f
                setColor(Color.parseColor("#1F1F1C"))
                setStroke((1 * density).toInt(), Color.parseColor("#2B2A25"))
            }
        }
        header.addView(badge)

        statusText = TextView(this).apply {
            text = "  Tap mic to dictate offline"
            setTextColor(Color.parseColor("#969288"))
            textSize = 12.5f
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }
        header.addView(statusText)

        val switchBtn = Button(this).apply {
            text = "KB"
            setTextColor(Color.parseColor("#F4F3EE"))
            setBackgroundColor(Color.TRANSPARENT)
            setOnClickListener {
                val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
                imm?.showInputMethodPicker()
            }
        }
        header.addView(switchBtn)
        root.addView(header)

        val controls = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(0, (12 * density).toInt(), 0, 0)
        }

        val backspaceBtn = Button(this).apply {
            text = "⌫"
            textSize = 19f
            setTextColor(Color.parseColor("#F4F3EE"))
            background = GradientDrawable().apply {
                cornerRadius = 10 * density
                setColor(Color.parseColor("#1F1F1C"))
                setStroke((1 * density).toInt(), Color.parseColor("#2B2A25"))
            }
            setOnClickListener {
                performHapticFeedback(android.view.HapticFeedbackConstants.KEYBOARD_TAP)
                currentInputConnection?.deleteSurroundingText(1, 0)
            }
        }
        controls.addView(
            backspaceBtn,
            LinearLayout.LayoutParams((64 * density).toInt(), (52 * density).toInt()).apply {
                marginEnd = (18 * density).toInt()
            },
        )

        val micSize = (68 * density).toInt()
        micButton = ImageButton(this).apply {
            setImageResource(android.R.drawable.ic_btn_speak_now)
            setColorFilter(Color.WHITE)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#E6482E"))
                setStroke((2 * density).toInt(), Color.parseColor("#2B2A25"))
            }
            contentDescription = "VoiceType Mic"
            setOnClickListener {
                performHapticFeedback(android.view.HapticFeedbackConstants.CONTEXT_CLICK)
                toggleDictation()
            }
        }
        controls.addView(micButton, LinearLayout.LayoutParams(micSize, micSize))

        val enterBtn = Button(this).apply {
            text = "↵"
            textSize = 19f
            setTextColor(Color.parseColor("#F4F3EE"))
            background = GradientDrawable().apply {
                cornerRadius = 10 * density
                setColor(Color.parseColor("#1F1F1C"))
                setStroke((1 * density).toInt(), Color.parseColor("#2B2A25"))
            }
            setOnClickListener {
                performHapticFeedback(android.view.HapticFeedbackConstants.KEYBOARD_TAP)
                sendDownUpKeyEvents(KeyEvent.KEYCODE_ENTER)
            }
        }
        controls.addView(
            enterBtn,
            LinearLayout.LayoutParams((64 * density).toInt(), (52 * density).toInt()).apply {
                marginStart = (18 * density).toInt()
            },
        )

        root.addView(controls)
        updateMicVisual(TinyAsrEngineManager.isRecording())
        return root
    }

    private fun toggleDictation() {
        if (TinyAsrEngineManager.isRecording()) {
            TinyAsrEngineManager.stop()
            return
        }
        val prefs = getSharedPreferences("voicetype_prefs", Context.MODE_PRIVATE)
        val packId = prefs.getString("active_pack_id", "en-ru-uk") ?: "en-ru-uk"
        val lang = prefs.getString("active_language", "en") ?: "en"
        val beam = prefs.getInt("beam_width", 4)
        val lowCpu = prefs.getBoolean("low_cpu", false)
        val tinyPar = prefs.getBoolean("use_tinypar", true)
        val threads = prefs.getInt("cpu_threads", 2)
        val ctxHint = prefs.getString("context_biasing", null)
        val hinglish = prefs.getBoolean("hinglish_transliterate", false)

        TinyAsrEngineManager.start(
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
    }

    fun commitDelta(delta: String) {
        if (delta.isEmpty()) return
        currentInputConnection?.commitText(delta, 1)
    }

    private fun updateMicVisual(recording: Boolean) {
        val color = if (recording) "#FF5A3D" else "#E6482E"
        val stroke = if (recording) "#FBECE9" else "#2B2A25"
        (micButton?.background as? GradientDrawable)?.apply {
            setColor(Color.parseColor(color))
            setStroke((2 * resources.displayMetrics.density).toInt(), Color.parseColor(stroke))
        }
        statusText?.text = if (recording) {
            "  REC · Listening offline..."
        } else {
            "  Tap mic to dictate offline"
        }
    }

    override fun onRecordingStateChanged(isRecording: Boolean, languageCode: String) {
        updateMicVisual(isRecording)
    }

    override fun onEvents(jsonEvents: String, audioLevel: Float, languageCode: String) {
        // Real committed text is handled in onCommittedTextDelta / commitDelta.
    }

    override fun onCommittedTextDelta(delta: String, languageCode: String) {
        // Committed on main thread from TinyAsrEngineManager.
    }

    override fun onError(message: String) {
        statusText?.text = "  $message"
        updateMicVisual(false)
    }

    companion object {
        @Volatile
        var instance: VoiceTypeInputMethodService? = null
            private set
    }
}
