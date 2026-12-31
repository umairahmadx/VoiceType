package dev.voicetype.voicetype

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.ClipData
import android.content.ClipboardManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo

/**
 * Safely injects incremental offline TinyASR text deltas into the currently
 * focused editable input field across active and interactive windows.
 *
 * Verified fixes (Goldfish v2):
 * - Rejects non-editable and password fields (no secret leakage).
 * - Ignores placeholder hint text (`isShowingHintText`).
 * - Handles full selection range `[start, end]` and `-1` cursors (appends safely).
 * - Restores cursor position with `ACTION_SET_SELECTION`.
 * - Script-aware spacing (no duplicate or bogus spaces for CJK/Thai/Lao/Khmer/punct).
 * - Coalesced clipboard save & guaranteed restore on `ACTION_PASTE` fallback and `onDestroy`.
 * - Cleans up BOTH `AccessibilityNodeInfo` and `AccessibilityWindowInfo` on API < 33.
 * - Exact `ComponentName` check in `isEnabled(context)`.
 */
class VoiceTypeAccessibilityService : AccessibilityService() {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingRestoreClip: ClipData? = null
    private var hasPendingRestore = false
    private val restoreRunnable = Runnable { performClipboardRestore() }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // No screen content is logged, stored, or transmitted.
    }

    override fun onInterrupt() {
        // No-op.
    }

    override fun onUnbind(intent: Intent?): Boolean {
        if (instance === this) {
            instance = null
        }
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        performClipboardRestore()
        mainHandler.removeCallbacksAndMessages(null)
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    fun injectDelta(
        delta: String,
        autoPasteFallback: Boolean,
        usesSpaces: Boolean,
    ): Boolean {
        if (delta.isEmpty()) return true
        val focused = findFocusedEditableNode() ?: return false
        try {
            if (!focused.isEditable || focused.isPassword) {
                return false
            }

            val isHint = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                focused.isShowingHintText
            val existing = if (isHint) "" else focused.text?.toString().orEmpty()

            val rawStart = focused.textSelectionStart
            val rawEnd = focused.textSelectionEnd
            val selStart: Int
            val selEnd: Int
            if (rawStart < 0 || rawEnd < 0) {
                selStart = existing.length
                selEnd = existing.length
            } else {
                selStart = minOf(rawStart, rawEnd).coerceIn(0, existing.length)
                selEnd = maxOf(rawStart, rawEnd).coerceIn(0, existing.length)
            }

            val prefix = existing.substring(0, selStart)
            val suffix = existing.substring(selEnd)
            val normalizedDelta = if (usesSpaces && (prefix.isEmpty() || prefix.last().isWhitespace())) {
                delta.trimStart()
            } else {
                delta
            }
            if (normalizedDelta.isEmpty()) return true

            val needsSpace = usesSpaces &&
                prefix.isNotEmpty() &&
                !prefix.last().isWhitespace() &&
                !normalizedDelta.first().isWhitespace() &&
                !isLeadingPunctuation(normalizedDelta.first())
            val insertion = if (needsSpace) " $normalizedDelta" else normalizedDelta
            val merged = "$prefix$insertion$suffix"
            val newCursor = prefix.length + insertion.length

            val setArgs = Bundle().apply {
                putCharSequence(
                    AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
                    merged,
                )
            }
            if (focused.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, setArgs)) {
                val selArgs = Bundle().apply {
                    putInt(AccessibilityNodeInfo.ACTION_ARGUMENT_SELECTION_START_INT, newCursor)
                    putInt(AccessibilityNodeInfo.ACTION_ARGUMENT_SELECTION_END_INT, newCursor)
                }
                focused.performAction(AccessibilityNodeInfo.ACTION_SET_SELECTION, selArgs)
                return true
            }

            if (autoPasteFallback) {
                return pasteWithClipboardRestore(focused, insertion)
            }
            return false
        } finally {
            recycleNodeCompat(focused)
        }
    }

    private fun pasteWithClipboardRestore(
        focused: AccessibilityNodeInfo,
        text: String,
    ): Boolean {
        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        if (!hasPendingRestore) {
            pendingRestoreClip = try {
                clipboard.primaryClip
            } catch (_: SecurityException) {
                null
            }
            hasPendingRestore = true
        }
        mainHandler.removeCallbacks(restoreRunnable)
        clipboard.setPrimaryClip(ClipData.newPlainText("VoiceType", text))
        val pasted = focused.performAction(AccessibilityNodeInfo.ACTION_PASTE)
        if (!pasted) {
            performClipboardRestore()
            return false
        }
        mainHandler.postDelayed(restoreRunnable, 250L)
        return true
    }

    private fun performClipboardRestore() {
        if (!hasPendingRestore) return
        val saved = pendingRestoreClip
        pendingRestoreClip = null
        hasPendingRestore = false
        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager ?: return
        try {
            if (saved != null) {
                clipboard.setPrimaryClip(saved)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                clipboard.clearPrimaryClip()
            }
        } catch (_: Exception) {
            // Best-effort clipboard restore.
        }
    }

    private fun findFocusedEditableNode(): AccessibilityNodeInfo? {
        val activeRoot = rootInActiveWindow
        if (activeRoot != null) {
            val found = try {
                activeRoot.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
            } finally {
                recycleNodeCompat(activeRoot)
            }
            if (found != null) return found
        }

        val interactiveWindows = windows ?: return null
        var result: AccessibilityNodeInfo? = null
        for (window in interactiveWindows) {
            try {
                if (result == null) {
                    val root = window.root
                    if (root != null) {
                        result = try {
                            root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
                        } finally {
                            recycleNodeCompat(root)
                        }
                    }
                }
            } finally {
                recycleWindowCompat(window)
            }
        }
        return result
    }

    private fun isLeadingPunctuation(ch: Char): Boolean {
        return ch in ".,!?;:)]}。？！、，；：।॥،؛؟۔…"
    }

    private fun recycleNodeCompat(node: AccessibilityNodeInfo?) {
        if (node != null && Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            @Suppress("DEPRECATION")
            node.recycle()
        }
    }

    private fun recycleWindowCompat(window: AccessibilityWindowInfo?) {
        if (window != null && Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            @Suppress("DEPRECATION")
            window.recycle()
        }
    }

    companion object {
        @Volatile
        var instance: VoiceTypeAccessibilityService? = null
            private set

        fun isEnabled(context: Context): Boolean {
            if (instance != null) return true
            val expected = ComponentName(context, VoiceTypeAccessibilityService::class.java)
            val am = context.getSystemService(Context.ACCESSIBILITY_SERVICE)
                as? AccessibilityManager ?: return false
            val enabled = am.getEnabledAccessibilityServiceList(
                AccessibilityServiceInfo.FEEDBACK_ALL_MASK,
            )
            if (enabled.any {
                    val info = it.resolveInfo?.serviceInfo ?: return@any false
                    ComponentName(info.packageName, info.name) == expected
                }
            ) {
                return true
            }
            val setting = Settings.Secure.getString(
                context.contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            ).orEmpty()
            return setting.split(':').any { entry ->
                ComponentName.unflattenFromString(entry) == expected
            }
        }
    }
}
