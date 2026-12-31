#define _GNU_SOURCE
#include <jni.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <sched.h>
#include <android/log.h>

#include "tinyasr.h"

#define LOG_TAG "TinyAsrJNI"
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)

static int pin_to_big_cores(void) {
    int cap[CPU_SETSIZE];
    int n = 0;
    int max = 0;
    int big = 0;

    for (; n < CPU_SETSIZE; n++) {
        char path[64];
        snprintf(path, sizeof(path), "/sys/devices/system/cpu/cpu%d/cpu_capacity", n);
        FILE *f = fopen(path, "r");
        if (f == NULL) break;
        if (fscanf(f, "%d", &cap[n]) != 1) cap[n] = 0;
        fclose(f);
        if (cap[n] > max) max = cap[n];
    }

    cpu_set_t set;
    CPU_ZERO(&set);
    for (int i = 0; i < n; i++) {
        if (max > 0 && cap[i] * 10 >= max * 9) {
            CPU_SET(i, &set);
            big++;
        }
    }
    if (big > 0) {
        sched_setaffinity(0, sizeof(set), &set);
    }
    return big;
}

static void throw_runtime(JNIEnv *env, const char *msg) {
    jclass ex = (*env)->FindClass(env, "java/lang/IllegalStateException");
    if (ex != NULL) {
        (*env)->ThrowNew(env, ex, msg != NULL ? msg : "TinyASR error");
    }
}

JNIEXPORT jint JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativeVersion(JNIEnv *env, jclass clazz) {
    (void)env;
    (void)clazz;
    return (jint)tinyasr_version();
}

JNIEXPORT jint JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativePinToBigCores(JNIEnv *env, jclass clazz) {
    (void)env;
    (void)clazz;
    return (jint)pin_to_big_cores();
}

JNIEXPORT jlong JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativeLoadModel(
    JNIEnv *env,
    jclass clazz,
    jstring asrPathJ,
    jstring vadPathJ,
    jstring paraPathJ,
    jint requestedThreads
) {
    (void)clazz;
    if (asrPathJ == NULL || vadPathJ == NULL) {
        throw_runtime(env, "ASR or VAD model path is null");
        return 0L;
    }

    const char *asrPath = (*env)->GetStringUTFChars(env, asrPathJ, NULL);
    const char *vadPath = (*env)->GetStringUTFChars(env, vadPathJ, NULL);
    const char *paraPath = (paraPathJ != NULL)
        ? (*env)->GetStringUTFChars(env, paraPathJ, NULL)
        : NULL;

    char err[512];
    err[0] = '\0';

    tinyasr_models *models = tinyasr_load_file(asrPath, vadPath, err, sizeof(err));
    if (models == NULL) {
        err[sizeof(err) - 1] = '\0';
        LOGE("tinyasr_load_file failed: %s", err);
        throw_runtime(env, err[0] ? err : "tinyasr_load_file returned NULL");
        goto cleanup;
    }

    if (paraPath != NULL && paraPath[0] != '\0') {
        err[0] = '\0';
        if (tinyasr_set_para_file(models, paraPath, err, sizeof(err)) != 1) {
            err[sizeof(err) - 1] = '\0';
            LOGE("tinyasr_set_para_file warning: %s", err);
        }
    }

    int threads = requestedThreads > 0 ? requestedThreads : 2;
    if (threads > 4) threads = 4;
    tinyasr_set_threads(models, (uint32_t)threads);
    LOGI("Loaded TinyASR model %s (threads=%d)", asrPath, threads);

cleanup:
    if (asrPath != NULL) (*env)->ReleaseStringUTFChars(env, asrPathJ, asrPath);
    if (vadPath != NULL) (*env)->ReleaseStringUTFChars(env, vadPathJ, vadPath);
    if (paraPath != NULL) (*env)->ReleaseStringUTFChars(env, paraPathJ, paraPath);
    return (jlong)(intptr_t)models;
}

JNIEXPORT void JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativeFreeModel(JNIEnv *env, jclass clazz, jlong handle) {
    (void)env;
    (void)clazz;
    if (handle != 0L) {
        tinyasr_free((tinyasr_models *)(intptr_t)handle);
    }
}

JNIEXPORT jlong JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativeSessionNew(
    JNIEnv *env,
    jclass clazz,
    jlong modelHandle,
    jstring langJ,
    jint beam,
    jboolean lowCpu,
    jstring contextHintJ
) {
    (void)clazz;
    if (modelHandle == 0L || langJ == NULL) {
        throw_runtime(env, "Model handle or language code is null");
        return 0L;
    }

    tinyasr_models *models = (tinyasr_models *)(intptr_t)modelHandle;
    const char *lang = (*env)->GetStringUTFChars(env, langJ, NULL);
    const char *ctx = (contextHintJ != NULL)
        ? (*env)->GetStringUTFChars(env, contextHintJ, NULL)
        : NULL;

    char err[512];
    err[0] = '\0';

    tinyasr_session *session = tinyasr_session_new(
        models,
        lang,
        NULL,
        (uint32_t)(beam == 1 ? 1 : 4),
        lowCpu ? 1 : 0,
        err,
        sizeof(err)
    );

    if (session == NULL) {
        err[sizeof(err) - 1] = '\0';
        LOGE("tinyasr_session_new(%s) failed: %s", lang, err);
        throw_runtime(env, err[0] ? err : "tinyasr_session_new returned NULL");
    } else if (ctx != NULL && ctx[0] != '\0') {
        tinyasr_session_set_context(session, ctx, NULL, NULL, 1.5f);
    }

    if (lang != NULL) (*env)->ReleaseStringUTFChars(env, langJ, lang);
    if (ctx != NULL) (*env)->ReleaseStringUTFChars(env, contextHintJ, ctx);
    return (jlong)(intptr_t)session;
}

JNIEXPORT jstring JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativeSessionPush(
    JNIEnv *env,
    jclass clazz,
    jlong sessionHandle,
    jfloatArray pcmArray,
    jint length
) {
    (void)clazz;
    if (sessionHandle == 0L || pcmArray == NULL || length <= 0) {
        return NULL;
    }
    jfloat *pcm = (*env)->GetFloatArrayElements(env, pcmArray, NULL);
    if (pcm == NULL) return NULL;

    const char *json = tinyasr_session_push(
        (tinyasr_session *)(intptr_t)sessionHandle,
        (const float *)pcm,
        (size_t)length
    );

    jstring out = NULL;
    if (json != NULL && json[0] != '\0') {
        out = (*env)->NewStringUTF(env, json);
    }

    (*env)->ReleaseFloatArrayElements(env, pcmArray, pcm, JNI_ABORT);
    return out;
}

JNIEXPORT jstring JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativeSessionFinish(
    JNIEnv *env,
    jclass clazz,
    jlong sessionHandle
) {
    (void)clazz;
    if (sessionHandle == 0L) return NULL;
    const char *json = tinyasr_session_finish(
        (tinyasr_session *)(intptr_t)sessionHandle
    );
    if (json != NULL && json[0] != '\0') {
        return (*env)->NewStringUTF(env, json);
    }
    return NULL;
}

JNIEXPORT void JNICALL
Java_dev_voicetype_voicetype_TinyAsrJni_nativeSessionFree(
    JNIEnv *env,
    jclass clazz,
    jlong sessionHandle
) {
    (void)env;
    (void)clazz;
    if (sessionHandle != 0L) {
        tinyasr_session_free((tinyasr_session *)(intptr_t)sessionHandle);
    }
}
