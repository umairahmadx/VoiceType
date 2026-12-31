import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart';

/// Opaque C structs matching `include/tinyasr.h` (API version 10).
final class TinyAsrModelsOpaque extends ffi.Opaque {}

final class TinyAsrSessionOpaque extends ffi.Opaque {}

typedef TinyAsrVersionC = ffi.Uint32 Function();
typedef TinyAsrVersionDart = int Function();

typedef TinyAsrLoadFileC = ffi.Pointer<TinyAsrModelsOpaque> Function(
  ffi.Pointer<Utf8> asrPath,
  ffi.Pointer<Utf8> vadPath,
  ffi.Pointer<Utf8> err,
  ffi.Size errLen,
);
typedef TinyAsrLoadFileDart = ffi.Pointer<TinyAsrModelsOpaque> Function(
  ffi.Pointer<Utf8> asrPath,
  ffi.Pointer<Utf8> vadPath,
  ffi.Pointer<Utf8> err,
  int errLen,
);

typedef TinyAsrSetParaFileC = ffi.Int32 Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  ffi.Pointer<Utf8> paraPath,
  ffi.Pointer<Utf8> err,
  ffi.Size errLen,
);
typedef TinyAsrSetParaFileDart = int Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  ffi.Pointer<Utf8> paraPath,
  ffi.Pointer<Utf8> err,
  int errLen,
);

typedef TinyAsrFreeC = ffi.Void Function(ffi.Pointer<TinyAsrModelsOpaque> m);
typedef TinyAsrFreeDart = void Function(ffi.Pointer<TinyAsrModelsOpaque> m);

typedef TinyAsrSetThreadsC = ffi.Void Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  ffi.Uint32 threads,
);
typedef TinyAsrSetThreadsDart = void Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  int threads,
);

typedef TinyAsrSessionNewC = ffi.Pointer<TinyAsrSessionOpaque> Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  ffi.Pointer<Utf8> lang,
  ffi.Pointer<ffi.Void> clock,
  ffi.Uint32 beam,
  ffi.Int32 lowCpu,
  ffi.Pointer<Utf8> err,
  ffi.Size errLen,
);
typedef TinyAsrSessionNewDart = ffi.Pointer<TinyAsrSessionOpaque> Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  ffi.Pointer<Utf8> lang,
  ffi.Pointer<ffi.Void> clock,
  int beam,
  int lowCpu,
  ffi.Pointer<Utf8> err,
  int errLen,
);

typedef TinyAsrSessionPushC = ffi.Pointer<Utf8> Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
  ffi.Pointer<ffi.Float> pcm,
  ffi.Size n,
);
typedef TinyAsrSessionPushDart = ffi.Pointer<Utf8> Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
  ffi.Pointer<ffi.Float> pcm,
  int n,
);

typedef TinyAsrSessionFinishC = ffi.Pointer<Utf8> Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
);
typedef TinyAsrSessionFinishDart = ffi.Pointer<Utf8> Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
);

typedef TinyAsrSessionSetContextC = ffi.Void Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
  ffi.Pointer<Utf8> title,
  ffi.Pointer<Utf8> description,
  ffi.Pointer<Utf8> caption,
  ffi.Float score,
);
typedef TinyAsrSessionSetContextDart = void Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
  ffi.Pointer<Utf8> title,
  ffi.Pointer<Utf8> description,
  ffi.Pointer<Utf8> caption,
  double score,
);

typedef TinyAsrSessionFreeC = ffi.Void Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
);
typedef TinyAsrSessionFreeDart = void Function(
  ffi.Pointer<TinyAsrSessionOpaque> s,
);

/// Hardened `dart:ffi` bindings to Telegram's `libtinyasr` C API (v10).
///
/// NOTE: Per `include/tinyasr.h`, returned JSON pointers are owned by the
/// session object and remain valid only until the next call on that session.
/// Do NOT call `calloc.free` on returned pointers, and run inference on a
/// dedicated worker isolate to prevent UI-thread ANRs.
class TinyAsrNativeBindings {
  TinyAsrNativeBindings._(this._lib) {
    tinyasrVersion = _lib.lookupFunction<TinyAsrVersionC, TinyAsrVersionDart>(
      'tinyasr_version',
    );
    tinyasrLoadFile =
        _lib.lookupFunction<TinyAsrLoadFileC, TinyAsrLoadFileDart>(
      'tinyasr_load_file',
    );
    tinyasrSetParaFile =
        _lib.lookupFunction<TinyAsrSetParaFileC, TinyAsrSetParaFileDart>(
      'tinyasr_set_para_file',
    );
    tinyasrFree = _lib.lookupFunction<TinyAsrFreeC, TinyAsrFreeDart>(
      'tinyasr_free',
    );
    tinyasrSetThreads =
        _lib.lookupFunction<TinyAsrSetThreadsC, TinyAsrSetThreadsDart>(
      'tinyasr_set_threads',
    );
    tinyasrSessionNew =
        _lib.lookupFunction<TinyAsrSessionNewC, TinyAsrSessionNewDart>(
      'tinyasr_session_new',
    );
    tinyasrSessionPush =
        _lib.lookupFunction<TinyAsrSessionPushC, TinyAsrSessionPushDart>(
      'tinyasr_session_push',
    );
    tinyasrSessionFinish =
        _lib.lookupFunction<TinyAsrSessionFinishC, TinyAsrSessionFinishDart>(
      'tinyasr_session_finish',
    );
    tinyasrSessionSetContext = _lib.lookupFunction<TinyAsrSessionSetContextC,
        TinyAsrSessionSetContextDart>(
      'tinyasr_session_set_context',
    );
    tinyasrSessionFree =
        _lib.lookupFunction<TinyAsrSessionFreeC, TinyAsrSessionFreeDart>(
      'tinyasr_session_free',
    );
  }

  static const int expectedApiVersion = 10;
  static const int _errorBufferBytes = 512;

  static String? lastLoadError;

  final ffi.DynamicLibrary _lib;

  late final TinyAsrVersionDart tinyasrVersion;
  late final TinyAsrLoadFileDart tinyasrLoadFile;
  late final TinyAsrSetParaFileDart tinyasrSetParaFile;
  late final TinyAsrFreeDart tinyasrFree;
  late final TinyAsrSetThreadsDart tinyasrSetThreads;
  late final TinyAsrSessionNewDart tinyasrSessionNew;
  late final TinyAsrSessionPushDart tinyasrSessionPush;
  late final TinyAsrSessionFinishDart tinyasrSessionFinish;
  late final TinyAsrSessionSetContextDart tinyasrSessionSetContext;
  late final TinyAsrSessionFreeDart tinyasrSessionFree;

  static TinyAsrNativeBindings? tryLoad() {
    try {
      final lib = Platform.isIOS || Platform.isMacOS
          ? ffi.DynamicLibrary.process()
          : Platform.isWindows
              ? ffi.DynamicLibrary.open('tinyasr.dll')
              : ffi.DynamicLibrary.open('libtinyasr.so');
      final bindings = TinyAsrNativeBindings._(lib);
      final actualVersion = bindings.tinyasrVersion();
      if (actualVersion != expectedApiVersion) {
        lastLoadError =
            'TinyASR ABI mismatch: expected v$expectedApiVersion, got v$actualVersion';
        return null;
      }
      lastLoadError = null;
      return bindings;
    } on Object catch (error) {
      lastLoadError = error.toString();
      return null;
    }
  }

  bool get isAvailable => true;

  int version() => tinyasrVersion();

  /// Safely validates loading a `.tzf` + Silero VAD + optional `.tpar` pack
  /// with explicit NUL termination and checked return codes.
  String? loadModelInfo({
    required String modelPath,
    required String vadPath,
    String? paraPath,
    int threads = 2,
  }) {
    final errBuf = calloc<ffi.Uint8>(_errorBufferBytes);
    final modelPtr = modelPath.toNativeUtf8();
    final vadPtr = vadPath.toNativeUtf8();
    try {
      errBuf[0] = 0;
      errBuf[_errorBufferBytes - 1] = 0;
      final models = tinyasrLoadFile(
        modelPtr,
        vadPtr,
        errBuf.cast<Utf8>(),
        _errorBufferBytes,
      );
      if (models == ffi.nullptr) {
        errBuf[_errorBufferBytes - 1] = 0;
        return errBuf.cast<Utf8>().toDartString();
      }
      try {
        tinyasrSetThreads(models, threads.clamp(1, 4));
        if (paraPath != null && paraPath.isNotEmpty) {
          final paraPtr = paraPath.toNativeUtf8();
          try {
            errBuf[0] = 0;
            final ok = tinyasrSetParaFile(
              models,
              paraPtr,
              errBuf.cast<Utf8>(),
              _errorBufferBytes,
            );
            if (ok != 1) {
              errBuf[_errorBufferBytes - 1] = 0;
              return 'tinyasr_set_para_file failed: ${errBuf.cast<Utf8>().toDartString()}';
            }
          } finally {
            calloc.free(paraPtr);
          }
        }
        return null;
      } finally {
        tinyasrFree(models);
      }
    } finally {
      calloc.free(modelPtr);
      calloc.free(vadPtr);
      calloc.free(errBuf);
    }
  }
}
