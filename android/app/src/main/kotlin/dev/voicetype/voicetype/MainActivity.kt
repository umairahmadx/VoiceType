package dev.voicetype.voicetype

import android.Manifest
import android.app.ForegroundServiceStartNotAllowedException
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Platform bridge connecting Flutter ViewModels directly to:
 * - [TinyAsrEngineManager] (real offline 16 kHz AudioRecord + JNI TinyASR)
 * - [FloatingMicService] (single system-wide floating mic button)
 * - [VoiceTypeInputMethodService] (Play-Protect-safe Voice Keyboard IME)
 */
class MainActivity : FlutterActivity() {

    private val channelName = "dev.voicetype/overlay"
    private val eventChannelName = "dev.voicetype/events"

    private var myEventSink: EventChannel.EventSink? = null
    private var pendingMicResult: MethodChannel.Result? = null
    private var pendingNotifResult: MethodChannel.Result? = null

    override fun onStart() {
        super.onStart()
        FloatingMicService.setVoiceTypeVisible(true)
    }

    override fun onStop() {
        FloatingMicService.setVoiceTypeVisible(false)
        super.onStop()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    myEventSink = events
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    if (eventSink === myEventSink) {
                        eventSink = null
                    }
                    myEventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermissions" -> result.success(currentPermissionsMap())
                    "requestPermission" -> handleRequestPermission(
                        call.argument<String>("permission"),
                        result,
                    )
                    "isNativeAvailable" -> result.success(
                        mapOf(
                            "loaded" to TinyAsrJni.isLoaded,
                            "version" to if (TinyAsrJni.isLoaded) TinyAsrJni.nativeVersion() else 0,
                            "error" to TinyAsrJni.loadError,
                        ),
                    )
                    "getModelsDirectory" -> {
                        result.success(TinyAsrEngineManager.modelsDir(this).absolutePath)
                    }
                    "listInstalledPacks" -> {
                        result.success(TinyAsrEngineManager.listInstalledPacks(this))
                    }
                    "deletePackFiles" -> {
                        val packId = call.argument<String>("packId").orEmpty()
                        result.success(TinyAsrEngineManager.deletePack(this, packId))
                    }
                    "saveEnginePrefs" -> {
                        val prefs = getSharedPreferences("voicetype_prefs", Context.MODE_PRIVATE)
                        prefs.edit()
                            .putString("active_pack_id", call.argument<String>("packId") ?: "en-ru-uk")
                            .putString("active_language", call.argument<String>("languageCode") ?: "en")
                            .putInt("beam_width", call.argument<Int>("beamWidth") ?: 4)
                            .putBoolean("low_cpu", call.argument<Boolean>("lowCpu") ?: false)
                            .putBoolean("use_tinypar", call.argument<Boolean>("useTinyPar") ?: true)
                            .putInt("cpu_threads", call.argument<Int>("cpuThreads") ?: 2)
                            .putBoolean("hinglish_transliterate", call.argument<Boolean>("hinglishTransliterate") ?: false)
                            .putString("context_biasing", call.argument<String>("contextBiasing"))
                            .apply()
                        result.success(null)
                    }
                    "startDictation" -> {
                        val ok = TinyAsrEngineManager.start(
                            context = this,
                            packId = call.argument<String>("packId") ?: "en-ru-uk",
                            languageCode = call.argument<String>("languageCode") ?: "en",
                            beamWidth = call.argument<Int>("beamWidth") ?: 4,
                            lowCpu = call.argument<Boolean>("lowCpu") ?: false,
                            useTinyPar = call.argument<Boolean>("useTinyPar") ?: true,
                            cpuThreads = call.argument<Int>("cpuThreads") ?: 2,
                            contextHint = call.argument<String>("contextBiasing"),
                            commitToTarget = call.argument<Boolean>("commitToTarget") ?: false,
                            hinglishTransliterate = call.argument<Boolean>("hinglishTransliterate") ?: false,
                        )
                        result.success(ok)
                    }
                    "stopDictation" -> {
                        TinyAsrEngineManager.stop()
                        result.success(null)
                    }
                    "openImePicker" -> {
                        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
                        imm?.showInputMethodPicker()
                        result.success(true)
                    }
                    "startOverlay" -> {
                        if (!Settings.canDrawOverlays(this)) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(this, FloatingMicService::class.java).apply {
                            action = FloatingMicService.ACTION_START
                            putExtra(
                                FloatingMicService.EXTRA_SIZE_DP,
                                (call.argument<Double>("sizeDp") ?: 58.0).toFloat(),
                            )
                            putExtra(
                                FloatingMicService.EXTRA_OPACITY,
                                (call.argument<Double>("opacity") ?: 0.94).toFloat(),
                            )
                            putExtra(
                                FloatingMicService.EXTRA_SNAP_TO_EDGE,
                                call.argument<Boolean>("snapToEdge") ?: true,
                            )
                            putExtra(
                                FloatingMicService.EXTRA_LANGUAGE,
                                call.argument<String>("languageCode") ?: "en",
                            )
                        }
                        try {
                            ContextCompat.startForegroundService(this, intent)
                            result.success(true)
                        } catch (e: SecurityException) {
                            result.error("FGS_SECURITY", e.message, null)
                        } catch (e: Exception) {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                                e is ForegroundServiceStartNotAllowedException
                            ) {
                                result.error("FGS_BG_BLOCKED", e.message, null)
                            } else {
                                result.error("FGS_ERROR", e.message, null)
                            }
                        }
                    }
                    "updateOverlayConfig" -> {
                        if (FloatingMicService.isRunning) {
                            val intent = Intent(this, FloatingMicService::class.java).apply {
                                action = FloatingMicService.ACTION_UPDATE_CONFIG
                                putExtra(
                                    FloatingMicService.EXTRA_SIZE_DP,
                                    (call.argument<Double>("sizeDp") ?: 58.0).toFloat(),
                                )
                                putExtra(
                                    FloatingMicService.EXTRA_OPACITY,
                                    (call.argument<Double>("opacity") ?: 0.94).toFloat(),
                                )
                                putExtra(
                                    FloatingMicService.EXTRA_SNAP_TO_EDGE,
                                    call.argument<Boolean>("snapToEdge") ?: true,
                                )
                                putExtra(
                                    FloatingMicService.EXTRA_LANGUAGE,
                                    call.argument<String>("languageCode") ?: "en",
                                )
                            }
                            try {
                                startService(intent)
                            } catch (_: IllegalStateException) {
                                // Ignore background start restrictions.
                            }
                        }
                        result.success(null)
                    }
                    "stopOverlay" -> {
                        stopService(Intent(this, FloatingMicService::class.java))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleRequestPermission(permission: String?, result: MethodChannel.Result) {
        when (permission) {
            "microphone" -> {
                if (hasPermission(Manifest.permission.RECORD_AUDIO)) {
                    result.success(true)
                    return
                }
                pendingMicResult?.success(false)
                pendingMicResult = result
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.RECORD_AUDIO),
                    REQ_MIC,
                )
            }
            "overlay" -> {
                if (Settings.canDrawOverlays(this)) {
                    result.success(true)
                    return
                }
                try {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName"),
                    )
                    startActivity(intent)
                } catch (_: ActivityNotFoundException) {
                    // OEM ROM without overlay settings activity.
                }
                result.success(Settings.canDrawOverlays(this))
            }
            "ime" -> {
                if (isVoiceImeEnabled()) {
                    result.success(true)
                    return
                }
                try {
                    startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                } catch (_: ActivityNotFoundException) {
                    // OEM ROM without IME settings activity.
                }
                result.success(isVoiceImeEnabled())
            }
            "notifications" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                    hasPermission(Manifest.permission.POST_NOTIFICATIONS)
                ) {
                    result.success(true)
                    return
                }
                pendingNotifResult?.success(false)
                pendingNotifResult = result
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    REQ_NOTIF,
                )
            }
            else -> result.success(false)
        }
    }

    private fun isVoiceImeEnabled(): Boolean {
        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
            ?: return false
        return imm.enabledInputMethodList.any { it.packageName == packageName }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        when (requestCode) {
            REQ_MIC -> {
                pendingMicResult?.success(granted)
                pendingMicResult = null
            }
            REQ_NOTIF -> {
                pendingNotifResult?.success(granted)
                pendingNotifResult = null
            }
        }
    }

    private fun currentPermissionsMap(): Map<String, Boolean> {
        return mapOf(
            "microphone" to hasPermission(Manifest.permission.RECORD_AUDIO),
            "overlay" to Settings.canDrawOverlays(this),
            "ime" to isVoiceImeEnabled(),
            "notifications" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                hasPermission(Manifest.permission.POST_NOTIFICATIONS)
            } else {
                true
            },
        )
    }

    private fun hasPermission(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(this, permission) ==
            PackageManager.PERMISSION_GRANTED
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (eventSink === myEventSink) {
            eventSink = null
        }
        myEventSink = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        if (eventSink === myEventSink) {
            eventSink = null
        }
        myEventSink = null
        pendingMicResult?.success(false)
        pendingMicResult = null
        pendingNotifResult?.success(false)
        pendingNotifResult = null
        super.onDestroy()
    }

    companion object {
        private const val REQ_MIC = 1001
        private const val REQ_NOTIF = 1002
        private val mainHandler = Handler(Looper.getMainLooper())

        @Volatile
        private var eventSink: EventChannel.EventSink? = null

        fun emitOverlayEvent(payload: Map<String, Any?>) {
            mainHandler.post {
                eventSink?.success(payload)
            }
        }
    }
}
