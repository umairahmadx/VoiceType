package dev.voicetype.voicetype

/**
 * JNI bridge to `libtinyasr_jni.so` (which links Telegram's `libtinyasr.a`
 * C API v10 statically).
 */
object TinyAsrJni {
    val isLoaded: Boolean
    val loadError: String?

    init {
        var loaded = false
        var err: String? = null
        try {
            System.loadLibrary("tinyasr_jni")
            loaded = true
        } catch (t: UnsatisfiedLinkError) {
            err = t.message ?: "libtinyasr_jni.so not found"
        }
        isLoaded = loaded
        loadError = err
    }

    @JvmStatic
    external fun nativeVersion(): Int

    @JvmStatic
    external fun nativePinToBigCores(): Int

    @JvmStatic
    external fun nativeLoadModel(
        asrPath: String,
        vadPath: String,
        paraPath: String?,
        requestedThreads: Int,
    ): Long

    @JvmStatic
    external fun nativeFreeModel(handle: Long)

    @JvmStatic
    external fun nativeSessionNew(
        modelHandle: Long,
        lang: String,
        beam: Int,
        lowCpu: Boolean,
        contextHint: String?,
    ): Long

    @JvmStatic
    external fun nativeSessionPush(
        sessionHandle: Long,
        pcm: FloatArray,
        length: Int,
    ): String?

    @JvmStatic
    external fun nativeSessionFinish(sessionHandle: Long): String?

    @JvmStatic
    external fun nativeSessionFree(sessionHandle: Long)
}
