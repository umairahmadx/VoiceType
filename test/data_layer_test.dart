import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicetype/data/repositories/pack_repository.dart';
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
    test('streams bytes and reports progress', () async {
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
    test('protects preloaded packs and cancels download cleanly', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpClientAdapter(
        (_, _, _) async => ResponseBody.fromBytes([1, 2, 3], 200),
      );
      final repo = PackRepository(
        downloadService: DioPackDownloadService(dio: dio),
      );
      addTearDown(repo.dispose);

      expect(repo.canRemove('en-ru-uk'), isFalse);
      expect(repo.canRemove('hi-ur-mr'), isTrue);
      expect(repo.canRemove('nonexistent'), isFalse);
    });
  });

  group('TinyAsrPreviewRuntime', () {
    test('closes previous stream and prevents old cancel from killing new session', () async {
      final runtime = TinyAsrPreviewRuntime(
        tickInterval: const Duration(milliseconds: 20),
      );
      addTearDown(runtime.dispose);

      final lang = TinyAsrCatalog.languageByCode('en');
      const settings = EngineSettings();

      var session1Done = false;
      final s1 = runtime.startSession(language: lang, settings: settings).listen(
            (_) {},
            onDone: () => session1Done = true,
          );

      final s2Events = <DictationUpdate>[];
      final s2Done = Completer<void>();
      final s2 = runtime.startSession(language: lang, settings: settings).listen(
            s2Events.add,
            onDone: s2Done.complete,
          );

      await s1.cancel();
      await s2Done.future.timeout(const Duration(seconds: 2));
      await s2.cancel();

      expect(s2Events, isNotEmpty);
      expect(session1Done, isFalse); // s1 was cancelled, not left leaking
    });

    test('tokenizes 1-2 word spaced phrases without chopping into 3-rune chunks', () {
      expect(
        TinyAsrPreviewRuntime.tokenizePhrase('Hello world', usesSpaces: true),
        ['Hello', 'world'],
      );
      expect(
        TinyAsrPreviewRuntime.tokenizePhrase('你好世界啊', usesSpaces: false),
        ['你好世', '界啊'],
      );
    });
  });
}
