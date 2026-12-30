import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart';

/// Opaque C structs matching `include/tinyasr.h` (API version 10).
final class TinyAsrModelsOpaque extends ffi.Opaque {}

final class TinyAsrSessionOpaque extends ffi.Opaque {}

final class TinyAsrFileOpaque extends ffi.Opaque {}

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

typedef TinyAsrChunkMsC = ffi.Uint32 Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
);
typedef TinyAsrChunkMsDart = int Function(ffi.Pointer<TinyAsrModelsOpaque> m);

typedef TinyAsrLangCountC = ffi.Uint32 Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
);
typedef TinyAsrLangCountDart = int Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
);

typedef TinyAsrLangC = ffi.Pointer<Utf8> Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  ffi.Uint32 index,
);
typedef TinyAsrLangDart = ffi.Pointer<Utf8> Function(
  ffi.Pointer<TinyAsrModelsOpaque> m,
  int index,
);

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

/// Direct `dart:ffi` bindings to Telegram's `libtinyasr` C API (v10).
///
/// Build the native library using `scripts/build_tinyasr_android.sh`
/// (from `https://github.com/dkaraush/tinyasr`, Apache-2.0).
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
    tinyasrChunkMs = _lib.lookupFunction<TinyAsrChunkMsC, TinyAsrChunkMsDart>(
      'tinyasr_chunk_ms',
    );
    tinyasrLangCount =
        _lib.lookupFunction<TinyAsrLangCountC, TinyAsrLangCountDart>(
      'tinyasr_lang_count',
    );
    tinyasrLang = _lib.lookupFunction<TinyAsrLangC, TinyAsrLangDart>(
      'tinyasr_lang',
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
    tinyasrSessionSetContext = _lib
        .lookupFunction<TinyAsrSessionSetContextC,
            TinyAsrSessionSetContextDart>(
      'tinyasr_session_set_context',
    );
    tinyasrSessionFree =
        _lib.lookupFunction<TinyAsrSessionFreeC, TinyAsrSessionFreeDart>(
      'tinyasr_session_free',
    );
  }

  final ffi.DynamicLibrary _lib;

  late final TinyAsrVersionDart tinyasrVersion;
  late final TinyAsrLoadFileDart tinyasrLoadFile;
  late final TinyAsrSetParaFileDart tinyasrSetParaFile;
  late final TinyAsrFreeDart tinyasrFree;
  late final TinyAsrChunkMsDart tinyasrChunkMs;
  late final TinyAsrLangCountDart tinyasrLangCount;
  late final TinyAsrLangDart tinyasrLang;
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
      return TinyAsrNativeBindings._(lib);
    } on Object {
      return null;
    }
  }

  bool get isAvailable => true;

  int version() => tinyasrVersion();

  /// Demonstrates safe streaming model load via `tinyasr_load_file`.
  String? loadModelInfo({
    required String modelPath,
    required String vadPath,
    String? paraPath,
    int threads = 2,
  }) {
    final errBuf = calloc<ffi.Uint8>(512).cast<Utf8>();
    final modelPtr = modelPath.toNativeUtf8();
    final vadPtr = vadPath.toNativeUtf8();
    try {
      final models = tinyasrLoadFile(modelPtr, vadPtr, errBuf, 512);
      if (models == ffi.nullptr) {
        return errBuf.toDartString();
      }
      try {
        tinyasrSetThreads(models, threads);
        if (paraPath != null && paraPath.isNotEmpty) {
          final paraPtr = paraPath.toNativeUtf8();
          try {
            tinyasrSetParaFile(models, paraPtr, errBuf, 512);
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
