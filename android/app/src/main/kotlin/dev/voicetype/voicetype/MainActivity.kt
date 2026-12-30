package dev.voicetype.voicetype

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "dev.voicetype/overlay"
    private val eventChannelName = "dev.voicetype/events"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermissions" -> {
                        result.success(
                            mapOf(
                                "microphone" to hasPermission(Manifest.permission.RECORD_AUDIO),
                                "overlay" to Settings.canDrawOverlays(this),
                                "accessibility" to VoiceTypeAccessibilityService.isEnabled(),
                                "notifications" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                    hasPermission(Manifest.permission.POST_NOTIFICATIONS)
                                } else {
                                    true
                                },
                            ),
                        )
                    }
                    "requestPermission" -> {
                        when (call.argument<String>("permission")) {
                            "microphone" -> {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.RECORD_AUDIO),
                                    REQ_MIC,
                                )
                                result.success(hasPermission(Manifest.permission.RECORD_AUDIO))
                            }
                            "overlay" -> {
                                if (!Settings.canDrawOverlays(this)) {
                                    val intent = Intent(
                                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                        Uri.parse("package:$packageName"),
                                    )
                                    startActivity(intent)
                                }
                                result.success(Settings.canDrawOverlays(this))
                            }
                            "accessibility" -> {
                                startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                                result.success(VoiceTypeAccessibilityService.isEnabled())
                            }
                            "notifications" -> {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                    ActivityCompat.requestPermissions(
                                        this,
                                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                        REQ_NOTIF,
                                    )
                                }
                                result.success(true)
                            }
                            else -> result.success(false)
                        }
                    }
                    "startOverlay" -> {
                        if (!Settings.canDrawOverlays(this)) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(this, FloatingMicService::class.java).apply {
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
                        ContextCompat.startForegroundService(this, intent)
                        result.success(true)
                    }
                    "stopOverlay" -> {
                        stopService(Intent(this, FloatingMicService::class.java))
                        result.success(null)
                    }
                    "injectText" -> {
                        val text = call.argument<String>("text").orEmpty()
                        val autoPaste = call.argument<Boolean>("autoPasteFallback") ?: true
                        val ok = VoiceTypeAccessibilityService.instance
                            ?.typeText(text, autoPaste) ?: false
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasPermission(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(this, permission) ==
            PackageManager.PERMISSION_GRANTED
    }

    companion object {
        private const val REQ_MIC = 1001
        private const val REQ_NOTIF = 1002

        @Volatile
        private var eventSink: EventChannel.EventSink? = null

        fun emitOverlayEvent(payload: Map<String, Any?>) {
            eventSink?.success(payload)
        }
    }
}
