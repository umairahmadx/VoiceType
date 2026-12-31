import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicetype/data/repositories/pack_repository.dart';
import 'package:voicetype/data/services/overlay_platform_service.dart';
import 'package:voicetype/data/services/pack_download_service.dart';
import 'package:voicetype/data/services/tinyasr_runtime.dart';
import 'package:voicetype/domain/app_states.dart';
import 'package:voicetype/domain/tinyasr_catalog.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) handler;

  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    callCount++;
    return handler(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('DioPackDownloadService', () {
    test('downloads gzipped pack, silero_vad, and tinypar to disk atomically', () async {
      final tempDir = Directory.systemTemp.createTempSync('voicetype_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final requestedUrls = <String>[];
      final fakeModelBytes = Uint8List.fromList(List<int>.filled(64, 7));
      final fakeGzBytes = Uint8List.fromList(gzip.encode(fakeModelBytes));

      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpClientAdapter((options, _, _) async {
        requestedUrls.add(options.uri.toString());
        return ResponseBody.fromBytes(
          fakeGzBytes,
          200,
          headers: {
            Headers.contentLengthHeader: ['${fakeGzBytes.length}'],
          },
        );
      });
      final service = DioPackDownloadService(dio: dio);
      final progressValues = <double>[];

      await service.downloadPack(
        packId: 'ar',
        modelsDirectory: tempDir.path,
        onProgress: progressValues.add,
      );

      expect(requestedUrls, contains(TinyAsrCatalog.sileroVadUrl));
      expect(requestedUrls, contains(TinyAsrCatalog.tinyparUrl));
      expect(requestedUrls, contains(TinyAsrCatalog.packById('ar').huggingFaceUrl));
      expect(File('${tempDir.path}/silero_vad.onnx').readAsBytesSync(), fakeModelBytes);
      expect(File('${tempDir.path}/tinypar.tpar').readAsBytesSync(), fakeModelBytes);
      expect(File('${tempDir.path}/ar.tzf').readAsBytesSync(), fakeModelBytes);
      expect(File('${tempDir.path}/ar.tzf.gz.part').existsSync(), isFalse);
      expect(progressValues.last, 1.0);
    });

    test('rejects corrupted non-gzip payload and cleans up temp file', () async {
      final tempDir = Directory.systemTemp.createTempSync('voicetype_corrupt_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpClientAdapter((_, _, _) async {
        return ResponseBody.fromString('not-a-gzip-file', 200);
      });
      final service = DioPackDownloadService(dio: dio);

      await expectLater(
        () => service.downloadPack(
          packId: 'ar',
          modelsDirectory: tempDir.path,
          onProgress: (_) {},
        ),
        throwsA(isA<PackDownloadException>()),
      );
      expect(File('${tempDir.path}/silero_vad.onnx').existsSync(), isFalse);
      expect(File('${tempDir.path}/silero_vad.onnx.gz.part').existsSync(), isFalse);
    });

    test('streams bytes in-memory when modelsDirectory is null', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpClientAdapter((options, _, _) async {
        final chunk = Uint8List.fromList([1, 2, 3, 4]);
        return ResponseBody.fromBytes(
          chunk,
          200,
          headers: {
            Headers.contentLengthHeader: ['4'],
          },
        );
      });
      final service = DioPackDownloadService(dio: dio);
      final progressValues = <double>[];

      await service.downloadPack(
        packId: 'ar',
        onProgress: progressValues.add,
      );

      expect(progressValues, isNotEmpty);
      expect(progressValues.last, 1.0);
    });

    test('retries transient 500 error and succeeds', () async {
      final dio = Dio();
      late _FakeHttpClientAdapter adapter;
      adapter = _FakeHttpClientAdapter((options, _, _) async {
        if (adapter.callCount == 1) {
          return ResponseBody.fromString('error', 500);
        }
        return ResponseBody.fromBytes([42, 43], 200);
      });
      dio.httpClientAdapter = adapter;
      final service = DioPackDownloadService(
        dio: dio,
        maxRetries: 2,
        retryDelay: const Duration(milliseconds: 5),
      );

      await service.downloadPack(packId: 'ar', onProgress: (_) {});
      expect(adapter.callCount, 2);
    });

    test('rejects unknown packId without hitting network', () async {
      final dio = Dio();
      final adapter = _FakeHttpClientAdapter(
        (_, _, _) async => ResponseBody.fromBytes([1], 200),
      );
      dio.httpClientAdapter = adapter;
      final service = DioPackDownloadService(dio: dio);

      await expectLater(
        () => service.downloadPack(packId: 'unknown', onProgress: (_) {}),
        throwsA(isA<PackDownloadException>()),
      );
      expect(adapter.callCount, 0);
    });

    test('propagates cancellation cleanly via CancelToken', () async {
      final dio = Dio();
      final completer = Completer<ResponseBody>();
      dio.httpClientAdapter = _FakeHttpClientAdapter(
        (_, _, cancelFuture) async {
          unawaited(
            cancelFuture?.then((_) {
              if (!completer.isCompleted) {
                completer.completeError(
                  DioException.requestCancelled(
                    requestOptions: RequestOptions(path: '/test'),
                    reason: 'cancelled',
                  ),
                );
              }
            }),
          );
          return completer.future;
        },
      );
      final service = DioPackDownloadService(dio: dio);
      final token = CancelToken();

      final future = service.downloadPack(
        packId: 'ar',
        onProgress: (_) {},
        cancelToken: token,
      );
      token.cancel('user cancelled');

      await expectLater(
        () => future,
        throwsA(
          isA<PackDownloadException>().having(
            (e) => e.isCancelled,
            'isCancelled',
            isTrue,
          ),
        ),
      );
    });
  });

  group('PackRepository', () {
    test('allows removing any pack when diskBacked is true and respects preloaded flag otherwise', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpClientAdapter(
        (_, _, _) async => ResponseBody.fromBytes([1, 2, 3], 200),
      );
      final repo = PackRepository(
        downloadService: DioPackDownloadService(dio: dio),
      );
      addTearDown(repo.dispose);

      expect(repo.canRemove('en-ru-uk'), isFalse);
      expect(repo.canRemove('en-ru-uk', diskBacked: true), isTrue);
      expect(repo.canRemove('hi-mr-ur'), isTrue);
      expect(repo.canRemove('nonexistent', diskBacked: true), isFalse);
    });
  });

  group('NativeTinyAsrRuntime', () {
    test('reports error honestly on non-Android platforms (zero fake transcript)', () async {
      final runtime = NativeTinyAsrRuntime(
        platformService: _NonAndroidOverlayStub(),
      );
      addTearDown(runtime.dispose);

      expect(runtime.isNativeLinked, isFalse);
      await expectLater(
        runtime.startSession(
          language: TinyAsrCatalog.languageByCode('en'),
          settings: const EngineSettings(),
          commitToTarget: false,
        ),
        emitsError(isA<StateError>()),
      );
    });
  });
}

class _NonAndroidOverlayStub extends MethodChannelOverlayPlatformService {
  @override
  bool get supportsSystemOverlay => false;
}
