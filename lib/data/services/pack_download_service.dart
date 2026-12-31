import 'dart:async';

import 'package:dio/dio.dart';

import '../../domain/tinyasr_catalog.dart';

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
  });

  void dispose();
}

/// Real **Dio** HTTP client for downloading Telegram TinyASR `.tzf.gz` packs
/// from Hugging Face with timeouts, bounded retry, real progress callbacks,
/// status validation, and clean `CancelToken` cancellation.
class DioPackDownloadService implements PackDownloadService {
  DioPackDownloadService({
    Dio? dio,
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 120),
                followRedirects: true,
                validateStatus: (status) =>
                    status != null && status >= 200 && status < 300,
              ),
            ),
       _ownsDio = dio == null;

  final Dio _dio;
  final bool _ownsDio;
  final int maxRetries;
  final Duration retryDelay;

  @override
  Future<void> downloadPack({
    required String packId,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final pack = TinyAsrCatalog.packByIdOrNull(packId);
    if (pack == null) {
      throw PackDownloadException('Unknown language pack: $packId');
    }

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
          pack.huggingFaceUrl,
          cancelToken: cancelToken,
          options: Options(responseType: ResponseType.bytes),
          onReceiveProgress: (received, total) {
            if (total > 0) {
              onProgress((received / total).clamp(0.0, 1.0));
            } else {
              // Chunked transfer fallback using declared pack size.
              final estimatedBytes = pack.sizeMiB * 1024 * 1024;
              onProgress((received / estimatedBytes).clamp(0.05, 0.99));
            }
          },
        );

        final bytes = response.data;
        if (bytes == null || bytes.isEmpty) {
          throw PackDownloadException('Empty response for ${pack.fileName}');
        }
        onProgress(1.0);
        return;
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel ||
            (cancelToken?.isCancelled ?? false)) {
          throw const PackDownloadException(
            'Download cancelled',
            isCancelled: true,
          );
        }
        final isRetryable = e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.connectionError ||
            (e.response?.statusCode != null && e.response!.statusCode! >= 500);
        if (isRetryable && attempt < maxRetries) {
          attempt++;
          final delay = Future<void>.delayed(retryDelay * attempt);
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
          continue;
        }
        final code = e.response?.statusCode;
        final reason = code != null ? 'HTTP $code' : (e.message ?? e.type.name);
        throw PackDownloadException('Failed to download ${pack.fileName}: $reason');
      }
    }
  }

  @override
  void dispose() {
    if (_ownsDio) {
      _dio.close(force: true);
    }
  }
}
