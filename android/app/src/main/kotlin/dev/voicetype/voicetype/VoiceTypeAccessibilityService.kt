package dev.voicetype.voicetype

import android.accessibilityservice.AccessibilityService
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Bundle
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Injects offline TinyASR transcripts directly into whichever text field is
 * currently focused on Android, with optional clipboard paste fallback.
 */
class VoiceTypeAccessibilityService : AccessibilityService() {

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Track only focus changes when needed; no screen content is logged or sent anywhere.
    }

    override fun onInterrupt() {
        // No-op.
    }

    override fun onDestroy() {
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    fun typeText(text: String, autoPasteFallback: Boolean): Boolean {
        val root = rootInActiveWindow ?: return false
        val focused = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT) ?: return false

        val existing = focused.text?.toString().orEmpty()
        val selectionEnd = focused.textSelectionEnd.coerceIn(0, existing.length)
        val merged = buildString {
            append(existing.substring(0, selectionEnd))
            if (selectionEnd > 0 && !existing[selectionEnd - 1].isWhitespace()) {
                append(' ')
            }
            append(text)
            if (selectionEnd < existing.length) {
                append(existing.substring(selectionEnd))
            }
        }

        val args = Bundle().apply {
            putCharSequence(
                AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
                merged,
            )
        }
        val setOk = focused.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
        if (setOk) return true

        if (autoPasteFallback) {
            val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            clipboard.setPrimaryClip(ClipData.newPlainText("VoiceType", text))
            return focused.performAction(AccessibilityNodeInfo.ACTION_PASTE)
        }
        return false
    }

    companion object {
        @Volatile
        var instance: VoiceTypeAccessibilityService? = null
            private set

        fun isEnabled(): Boolean = instance != null
    }
}
