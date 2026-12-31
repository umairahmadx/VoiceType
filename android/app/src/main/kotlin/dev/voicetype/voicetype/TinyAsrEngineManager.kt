package dev.voicetype.voicetype

import android.Manifest
import android.annotation.SuppressLint
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import org.json.JSONArray
import java.io.File
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.sqrt

/**
 * Single real offline TinyASR engine shared by:
 * - In-app Test Lab
 * - System-wide Floating Mic Button ([FloatingMicService])
 * - Voice Keyboard IME ([VoiceTypeInputMethodService])
 *
 * ZERO simulation. ZERO hardcoded phrases. Captures real 16 kHz mono PCM from
 * [AudioRecord] and streams float32 chunks into `tinyasr_session_push` on a
 * dedicated worker thread pinned to big CPU cores.
 */
object TinyAsrEngineManager {

    private const val TAG = "TinyAsrEngine"
    private const val SAMPLE_RATE = 16000
    private const val CHUNK_SAMPLES = 1600 // 100 ms chunks

    interface Listener {
        fun onRecordingStateChanged(isRecording: Boolean, languageCode: String)
        fun onEvents(jsonEvents: String, audioLevel: Float, languageCode: String)
        fun onCommittedTextDelta(delta: String, languageCode: String)
        fun onError(message: String)
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val listeners = CopyOnWriteArraySet<Listener>()
    private val recording = AtomicBoolean(false)
    private val modelLock = Any()

    @Volatile
    private var loadedModelHandle: Long = 0L

    @Volatile
    private var loadedPackId: String? = null

    @Volatile
    private var loadedParaEnabled: Boolean = false

    @Volatile
    private var activeLanguage: String = "en"

    private var workerThread: Thread? = null

    fun isRecording(): Boolean = recording.get()

    fun currentLanguage(): String = activeLanguage

    fun addListener(listener: Listener) {
        listeners.add(listener)
    }

    fun removeListener(listener: Listener) {
        listeners.remove(listener)
    }

    fun modelsDir(context: Context): File {
        val dir = File(context.filesDir, "tinyasr_models")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    fun listInstalledPacks(context: Context): List<String> {
        val dir = modelsDir(context)
        val vadFile = File(dir, "silero_vad.onnx")
        if (!vadFile.exists() || vadFile.length() < 100_000L) {
            return emptyList()
        }
        return dir.listFiles()
            ?.filter { it.isFile && it.name.endsWith(".tzf") && it.length() > 1_000_000L }
            ?.map { it.name.removeSuffix(".tzf") }
            ?.sorted()
            ?: emptyList()
    }

    fun deletePack(context: Context, packId: String): Boolean {
        val file = File(modelsDir(context), "$packId.tzf")
        synchronized(modelLock) {
            if (loadedPackId == packId && loadedModelHandle != 0L) {
                TinyAsrJni.nativeFreeModel(loadedModelHandle)
                loadedModelHandle = 0L
                loadedPackId = null
            }
        }
        return if (file.exists()) file.delete() else true
    }

    fun start(
        context: Context,
        packId: String,
        languageCode: String,
        beamWidth: Int = 4,
        lowCpu: Boolean = false,
        useTinyPar: Boolean = true,
        cpuThreads: Int = 2,
        contextHint: String? = null,
        commitToTarget: Boolean = false,
        hinglishTransliterate: Boolean = false,
    ): Boolean {
        val appCtx = context.applicationContext
        if (!TinyAsrJni.isLoaded) {
            notifyError("Native TinyASR library missing: ${TinyAsrJni.loadError ?: "unknown"}")
            return false
        }

        val hasMic = ContextCompat.checkSelfPermission(
            appCtx,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
        if (!hasMic) {
            notifyError("Microphone permission is required.")
            return false
        }

        val dir = modelsDir(appCtx)
        val asrFile = File(dir, "$packId.tzf")
        val vadFile = File(dir, "silero_vad.onnx")
        if (!asrFile.exists() || asrFile.length() < 1_000_000L) {
            notifyError("Download the $packId language pack first in Languages.")
            return false
        }
        if (!vadFile.exists() || vadFile.length() < 100_000L) {
            notifyError("Silero VAD model missing. Re-download the language pack.")
            return false
        }

        val paraFile = File(dir, "tinypar.tpar")
        val effectiveParaPath = if (useTinyPar && paraFile.exists() && paraFile.length() > 100_000L) {
            paraFile.absolutePath
        } else {
            null
        }

        stop()

        activeLanguage = languageCode
        recording.set(true)
        notifyState(true, languageCode)

        workerThread = Thread(
            {
                runSessionLoop(
                    appCtx = appCtx,
                    packId = packId,
                    asrPath = asrFile.absolutePath,
                    vadPath = vadFile.absolutePath,
                    paraPath = effectiveParaPath,
                    languageCode = languageCode,
                    beamWidth = beamWidth,
                    lowCpu = lowCpu,
                    threads = cpuThreads,
                    contextHint = contextHint,
                    commitToTarget = commitToTarget,
                    hinglishTransliterate = hinglishTransliterate,
                )
            },
            "TinyAsrWorker",
        ).apply {
            priority = Thread.MAX_PRIORITY - 1
            start()
        }
        return true
    }

    fun stop() {
        val wasRecording = recording.getAndSet(false)
        val thread = workerThread
        workerThread = null
        if (thread != null && thread !== Thread.currentThread()) {
            try {
                thread.join(2500L)
            } catch (_: InterruptedException) {
                // Ignore.
            }
        }
        if (wasRecording) {
            notifyState(false, activeLanguage)
        }
    }

    @SuppressLint("MissingPermission")
    private fun runSessionLoop(
        appCtx: Context,
        packId: String,
        asrPath: String,
        vadPath: String,
        paraPath: String?,
        languageCode: String,
        beamWidth: Int,
        lowCpu: Boolean,
        threads: Int,
        contextHint: String?,
        commitToTarget: Boolean,
        hinglishTransliterate: Boolean,
    ) {
        var audioRecord: AudioRecord? = null
        var sessionHandle = 0L
        val sessionTranscript = StringBuilder()

        try {
            val bigCores = TinyAsrJni.nativePinToBigCores()
            val effectiveThreads = if (bigCores > 0) minOf(threads.coerceIn(1, 4), bigCores) else threads.coerceIn(1, 4)

            val modelHandle = ensureModelLoaded(
                packId = packId,
                asrPath = asrPath,
                vadPath = vadPath,
                paraPath = paraPath,
                threads = effectiveThreads,
            )

            sessionHandle = TinyAsrJni.nativeSessionNew(
                modelHandle = modelHandle,
                lang = languageCode,
                beam = beamWidth,
                lowCpu = lowCpu,
                contextHint = contextHint,
            )
            if (sessionHandle == 0L) {
                throw IllegalStateException("Failed to create TinyASR session for '$languageCode'")
            }

            val minBufBytes = AudioRecord.getMinBufferSize(
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
            ).coerceAtLeast(CHUNK_SAMPLES * 2 * 4)

            audioRecord = AudioRecord(
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                minBufBytes * 2,
            )
            if (audioRecord.state != AudioRecord.STATE_INITIALIZED) {
                throw IllegalStateException("AudioRecord failed to initialize.")
            }

            val pcmShort = ShortArray(CHUNK_SAMPLES)
            val pcmFloat = FloatArray(CHUNK_SAMPLES)
            audioRecord.startRecording()

            while (recording.get()) {
                val read = audioRecord.read(pcmShort, 0, CHUNK_SAMPLES)
                if (read > 0) {
                    var sumSq = 0.0
                    for (i in 0 until read) {
                        val sample = pcmShort[i] / 32768.0f
                        pcmFloat[i] = sample
                        sumSq += (sample * sample).toDouble()
                    }
                    val rms = sqrt(sumSq / read).toFloat()
                    val level = (rms * 5.0f).coerceIn(0f, 1f)

                    val json = TinyAsrJni.nativeSessionPush(sessionHandle, pcmFloat, read)
                    if (!json.isNullOrEmpty()) {
                        processJsonEvents(
                            json = json,
                            audioLevel = level,
                            languageCode = languageCode,
                            commitToTarget = commitToTarget,
                            hinglishTransliterate = hinglishTransliterate,
                            sessionTranscript = sessionTranscript,
                        )
                    } else {
                        notifyEvents("[]", level, languageCode)
                    }
                } else if (read < 0) {
                    Log.w(TAG, "AudioRecord.read returned $read")
                    break
                }
            }

            // Final accurate second pass (beam=4 + optional tinypar)
            val tailJson = TinyAsrJni.nativeSessionFinish(sessionHandle)
            if (!tailJson.isNullOrEmpty()) {
                processJsonEvents(
                    json = tailJson,
                    audioLevel = 0f,
                    languageCode = languageCode,
                    commitToTarget = commitToTarget,
                    hinglishTransliterate = hinglishTransliterate,
                    sessionTranscript = sessionTranscript,
                )
            }

            // If user invoked via floating bubble without VoiceType IME active, copy transcript
            // so nothing they spoke is ever lost!
            if (commitToTarget && VoiceTypeInputMethodService.instance == null && sessionTranscript.isNotEmpty()) {
                val text = sessionTranscript.toString().trim()
                if (text.isNotEmpty()) {
                    mainHandler.post {
                        try {
                            val cb = appCtx.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                            cb.setPrimaryClip(ClipData.newPlainText("VoiceType", text))
                        } catch (_: Exception) {
                            // Best-effort clipboard copy.
                        }
                    }
                }
            }
        } catch (t: Throwable) {
            Log.e(TAG, "TinyASR session error", t)
            notifyError(t.message ?: "Speech recognition error")
        } finally {
            recording.set(false)
            try {
                audioRecord?.stop()
            } catch (_: Exception) {
            }
            audioRecord?.release()
            if (sessionHandle != 0L) {
                TinyAsrJni.nativeSessionFree(sessionHandle)
            }
            notifyState(false, languageCode)
        }
    }

    private fun ensureModelLoaded(
        packId: String,
        asrPath: String,
        vadPath: String,
        paraPath: String?,
        threads: Int,
    ): Long {
        val wantPara = paraPath != null
        synchronized(modelLock) {
            if (loadedModelHandle != 0L &&
                loadedPackId == packId &&
                loadedParaEnabled == wantPara
            ) {
                return loadedModelHandle
            }
            if (loadedModelHandle != 0L) {
                TinyAsrJni.nativeFreeModel(loadedModelHandle)
                loadedModelHandle = 0L
                loadedPackId = null
            }
            val handle = TinyAsrJni.nativeLoadModel(asrPath, vadPath, paraPath, threads)
            if (handle == 0L) {
                throw IllegalStateException("Failed to load TinyASR model '$packId'")
            }
            loadedModelHandle = handle
            loadedPackId = packId
            loadedParaEnabled = wantPara
            return handle
        }
    }

    private fun processJsonEvents(
        json: String,
        audioLevel: Float,
        languageCode: String,
        commitToTarget: Boolean,
        hinglishTransliterate: Boolean,
        sessionTranscript: StringBuilder,
    ) {
        notifyEvents(json, audioLevel, languageCode)
        try {
            val arr = JSONArray(json)
            val deltaBuilder = StringBuilder()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optString("type") == "commit") {
                    val words = obj.optJSONArray("words") ?: continue
                    for (j in 0 until words.length()) {
                        val rawWord = words.optJSONObject(j)?.optString("text").orEmpty()
                        val w = if (hinglishTransliterate) {
                            HinglishTransliterator.toHinglish(rawWord)
                        } else {
                            rawWord
                        }
                        if (w.isEmpty()) continue
                        if (w == "\n" || w == "\n\n") {
                            deltaBuilder.append(w)
                            sessionTranscript.append(w)
                        } else {
                            val needsSpace = usesSpaces(languageCode) &&
                                sessionTranscript.isNotEmpty() &&
                                !sessionTranscript.last().isWhitespace() &&
                                !isLeadingPunctuation(w.first())
                            if (needsSpace) {
                                deltaBuilder.append(' ')
                                sessionTranscript.append(' ')
                            }
                            deltaBuilder.append(w)
                            sessionTranscript.append(w)
                        }
                    }
                }
            }
            val delta = deltaBuilder.toString()
            if (delta.isNotEmpty()) {
                if (commitToTarget) {
                    mainHandler.post {
                        VoiceTypeInputMethodService.instance?.commitDelta(delta)
                    }
                }
                notifyDelta(delta, languageCode)
            }
        } catch (e: Exception) {
            Log.w(TAG, "Failed parsing TinyASR JSON events", e)
        }
    }

    private fun usesSpaces(code: String): Boolean {
        return code.lowercase() !in setOf(
            "zh", "zh-hans", "zh-hant", "yue", "ja", "ja-hira", "ja-kana", "th", "lo", "km", "my",
        )
    }

    private fun isLeadingPunctuation(ch: Char): Boolean {
        return ch in ".,!?;:)]}。？！、，；：।॥،؛؟۔…"
    }

    private fun notifyState(isRecording: Boolean, lang: String) {
        mainHandler.post {
            listeners.forEach { it.onRecordingStateChanged(isRecording, lang) }
            MainActivity.emitOverlayEvent(
                mapOf(
                    "event" to if (isRecording) "recording_started" else "recording_stopped",
                    "language" to lang,
                ),
            )
        }
    }

    private fun notifyEvents(json: String, level: Float, lang: String) {
        mainHandler.post {
            listeners.forEach { it.onEvents(json, level, lang) }
            MainActivity.emitOverlayEvent(
                mapOf(
                    "event" to "asr_events",
                    "json" to json,
                    "level" to level.toDouble(),
                    "language" to lang,
                ),
            )
        }
    }

    private fun notifyDelta(delta: String, lang: String) {
        mainHandler.post {
            listeners.forEach { it.onCommittedTextDelta(delta, lang) }
        }
    }

    private fun notifyError(message: String) {
        mainHandler.post {
            listeners.forEach { it.onError(message) }
            MainActivity.emitOverlayEvent(
                mapOf("event" to "error", "message" to message),
            )
        }
    }
}
