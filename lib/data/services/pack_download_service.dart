import 'dart:async';

import 'package:dio/dio.dart';

import '../../domain/tinyasr_catalog.dart';
import 'pack_file_store.dart';

class PackDownloadException implements Exception {
  const PackDownloadException(this.message, {this.isCancelled = false});

  final String message;
  final bool isCancelled;

  @override
  String toString() => message;
}

/// Abstract service so Repositories and tests can swap real Dio downloads
/// with deterministic fakes without hitting the network.
abstract interface class PackDownloadService {
  Future<void> downloadPack({
    required String packId,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
    String? modelsDirectory,
  });

  void dispose();
}

/// Real **Dio** HTTP client for downloading Telegram TinyASR `.tzf.gz` packs,
/// `silero_vad.onnx.gz`, and optional `tinypar.tpar.gz` from Hugging Face.
///
/// When [modelsDirectory] is provided on IO platforms (Android/desktop), files
/// are streamed straight to disk via `dio.download(...)`, verified for gzip
/// magic bytes (`0x1F, 0x8B`), decompressed atomically to `.tzf` / `.onnx` /
/// `.tpar`, and never discarded in memory.
class DioPackDownloadService implements PackDownloadService {
  DioPackDownloadService({
    Dio? dio,
    PackFileStore? fileStore,
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 400),
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 180),
                followRedirects: true,
                validateStatus: (status) =>
                    status != null && status >= 200 && status < 300,
              ),
            ),
        _fileStore = fileStore ?? const PackFileStore(),
        _ownsDio = dio == null;

  final Dio _dio;
  final PackFileStore _fileStore;
  final bool _ownsDio;
  final int maxRetries;
  final Duration retryDelay;

  static const int _minVadBytes = 100000;
  static const int _minTinyParBytes = 100000;

  @override
  Future<void> downloadPack({
    required String packId,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
    String? modelsDirectory,
  }) async {
    final pack = TinyAsrCatalog.packByIdOrNull(packId);
    if (pack == null) {
      throw PackDownloadException('Unknown language pack: $packId');
    }

    if (modelsDirectory != null && _fileStore.supportsDiskStorage) {
      await _fileStore.ensureDirectory(modelsDirectory);

      // 1. Ensure Silero VAD is present (required by tinyasr_load_file).
      final hasVad = await _fileStore.hasValidFile(
        modelsDirectory,
        TinyAsrCatalog.sileroVadFileName,
        _minVadBytes,
      );
      if (!hasVad) {
        await _downloadAndGunzip(
          url: TinyAsrCatalog.sileroVadUrl,
          dirPath: modelsDirectory,
          targetFileName: TinyAsrCatalog.sileroVadFileName,
          estimatedBytes: TinyAsrCatalog.sileroVadSizeMiB * 1024 * 1024,
          cancelToken: cancelToken,
          onProgress: (p) => onProgress((p * 0.08).clamp(0.01, 0.08)),
        );
      }

      // 2. Best-effort download of optional tinypar paragraph formatter (~0.7 MiB).
      final hasTinyPar = await _fileStore.hasValidFile(
        modelsDirectory,
        TinyAsrCatalog.tinyparFileName,
        _minTinyParBytes,
      );
      if (!hasTinyPar) {
        try {
          await _downloadAndGunzip(
            url: TinyAsrCatalog.tinyparUrl,
            dirPath: modelsDirectory,
            targetFileName: TinyAsrCatalog.tinyparFileName,
            estimatedBytes: TinyAsrCatalog.tinyparSizeMiB * 1024 * 1024,
            cancelToken: cancelToken,
            onProgress: (p) => onProgress((0.08 + p * 0.04).clamp(0.08, 0.12)),
          );
        } on PackDownloadException catch (e) {
          if (e.isCancelled) rethrow;
          // Optional formatter failure must not block the core ASR pack.
        }
      }

      final baseOffset = hasVad ? (hasTinyPar ? 0.0 : 0.04) : 0.12;
      final remaining = 1.0 - baseOffset;

      // 3. Stream, validate gzip header, and atomically decompress the ASR pack.
      await _downloadAndGunzip(
        url: pack.huggingFaceUrl,
        dirPath: modelsDirectory,
        targetFileName: '${pack.id}.tzf',
        estimatedBytes: pack.sizeMiB * 1024 * 1024,
        cancelToken: cancelToken,
        onProgress: (p) =>
            onProgress((baseOffset + p * remaining * 0.96).clamp(0.01, 0.98)),
      );
      onProgress(1.0);
      return;
    }

    // Web / non-disk fallback (keeps Dio request/retry/cancel semantics).
    await _downloadInMemory(
      url: pack.huggingFaceUrl,
      label: pack.fileName,
      estimatedBytes: pack.sizeMiB * 1024 * 1024,
      cancelToken: cancelToken,
      onProgress: onProgress,
    );
  }

  Future<void> _downloadAndGunzip({
    required String url,
    required String dirPath,
    required String targetFileName,
    required double estimatedBytes,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final gzPartPath = _fileStore.tempGzPath(dirPath, targetFileName);
    var attempt = 0;

    while (true) {
      if (cancelToken?.isCancelled ?? false) {
        await _fileStore.deleteIfExists(gzPartPath);
        throw const PackDownloadException(
          'Download cancelled',
          isCancelled: true,
        );
      }

      try {
        await _dio.download(
          url,
          gzPartPath,
          cancelToken: cancelToken,
          deleteOnError: true,
          onReceiveProgress: (received, total) {
            if (total > 0) {
              onProgress((received / total).clamp(0.0, 1.0));
            } else {
              onProgress((received / estimatedBytes).clamp(0.02, 0.98));
            }
          },
        );
        await _fileStore.gunzipAndCommit(
          gzPartPath: gzPartPath,
          dirPath: dirPath,
          targetFileName: targetFileName,
        );
        return;
      } on DioException catch (e) {
        await _fileStore.deleteIfExists(gzPartPath);
        if (await _shouldRetry(e, attempt, cancelToken)) {
          attempt++;
          continue;
        }
        _throwMappedDioError(e, targetFileName, cancelToken);
      } on FormatException catch (e) {
        await _fileStore.deleteIfExists(gzPartPath);
        throw PackDownloadException(
          'Corrupted download for $targetFileName: ${e.message}',
        );
      } on Object catch (e) {
        await _fileStore.deleteIfExists(gzPartPath);
        if (e is PackDownloadException) rethrow;
        throw PackDownloadException(
          'Failed saving $targetFileName: $e',
        );
      }
    }
  }

  Future<void> _downloadInMemory({
    required String url,
    required String label,
    required double estimatedBytes,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    var attempt = 0;
    while (true) {
      if (cancelToken?.isCancelled ?? false) {
        throw const PackDownloadException(
          'Download cancelled',
          isCancelled: true,
        );
      }

      try {
        final response = await _dio.get<List<int>>(
          url,
          cancelToken: cancelToken,
          options: Options(responseType: ResponseType.bytes),
          onReceiveProgress: (received, total) {
            if (total > 0) {
              onProgress((received / total).clamp(0.0, 1.0));
            } else {
              onProgress((received / estimatedBytes).clamp(0.05, 0.99));
            }
          },
        );

        final bytes = response.data;
        if (bytes == null || bytes.isEmpty) {
          throw PackDownloadException('Empty response for $label');
        }
        onProgress(1.0);
        return;
      } on DioException catch (e) {
        if (await _shouldRetry(e, attempt, cancelToken)) {
          attempt++;
          continue;
        }
        _throwMappedDioError(e, label, cancelToken);
      }
    }
  }

  Future<bool> _shouldRetry(
    DioException e,
    int attempt,
    CancelToken? cancelToken,
  ) async {
    if (e.type == DioExceptionType.cancel ||
        (cancelToken?.isCancelled ?? false)) {
      return false;
    }
    final isRetryable = e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError ||
        (e.response?.statusCode != null && e.response!.statusCode! >= 500);
    if (!isRetryable || attempt >= maxRetries) {
      return false;
    }
    final delay = Future<void>.delayed(retryDelay * (attempt + 1));
    if (cancelToken != null) {
      await Future.any([delay, cancelToken.whenCancel]);
      if (cancelToken.isCancelled) {
        throw const PackDownloadException(
          'Download cancelled',
          isCancelled: true,
        );
      }
    } else {
      await delay;
    }
    return true;
  }

  Never _throwMappedDioError(
    DioException e,
    String label,
    CancelToken? cancelToken,
  ) {
    if (e.type == DioExceptionType.cancel ||
        (cancelToken?.isCancelled ?? false)) {
      throw const PackDownloadException(
        'Download cancelled',
        isCancelled: true,
      );
    }
    final code = e.response?.statusCode;
    final reason = code != null ? 'HTTP $code' : (e.message ?? e.type.name);
    throw PackDownloadException('Failed to download $label: $reason');
  }

  @override
  void dispose() {
    if (_ownsDio) {
      _dio.close(force: true);
    }
  }
}
