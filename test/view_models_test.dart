import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicetype/data/services/overlay_platform_service.dart';
import 'package:voicetype/data/services/pack_download_service.dart';
import 'package:voicetype/data/services/tinyasr_runtime.dart';
import 'package:voicetype/domain/app_states.dart';
import 'package:voicetype/domain/language_pack.dart';
import 'package:voicetype/ui/view_models/dictation_vm.dart';
import 'package:voicetype/ui/view_models/overlay_vm.dart';
import 'package:voicetype/ui/view_models/packs_vm.dart';
import 'package:voicetype/ui/view_models/permissions_vm.dart';
import 'package:voicetype/ui/view_models/providers.dart';
import 'package:voicetype/ui/view_models/settings_vm.dart';

class _FakeOverlayPlatform implements OverlayPlatformService {
  @override
  bool supportsSystemOverlay = true;

  bool nextStartResult = true;
  Completer<bool>? pendingStart;
  final List<String> injectedDeltas = [];
  final List<bool> syncedRecordingStates = [];
  final List<OverlayConfig> updatedConfigs = [];
  final StreamController<OverlayPlatformEvent> eventsController =
      StreamController<OverlayPlatformEvent>.broadcast();

  @override
  Future<PermissionStatusState> checkPermissions() async =>
      const PermissionStatusState(microphone: true, overlay: true);

  @override
  Future<bool> requestPermission(PermissionKey key) async => true;

  @override
  Future<bool> startOverlay({
    required OverlayConfig config,
    required String languageCode,
  }) async {
    return pendingStart != null ? pendingStart!.future : nextStartResult;
  }

  @override
  Future<void> updateOverlayConfig({
    required OverlayConfig config,
    required String languageCode,
  }) async {
    updatedConfigs.add(config);
  }

  @override
  Future<void> syncRecordingState({required bool isRecording}) async {
    syncedRecordingStates.add(isRecording);
  }

  int stopCalls = 0;

  @override
  Future<void> stopOverlay() async {
    stopCalls++;
  }

  @override
  Future<bool> injectTextDelta({
    required String delta,
    required bool autoPasteFallback,
    required bool usesSpaces,
  }) async {
    injectedDeltas.add(delta);
    return true;
  }

  @override
  Stream<OverlayPlatformEvent> overlayEvents() => eventsController.stream;

  Future<void> dispose() => eventsController.close();
}

class _FakePackDownloader implements PackDownloadService {
  Completer<void>? pendingDownload;

  @override
  Future<void> downloadPack({
    required String packId,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    onProgress(0.5);
    if (pendingDownload != null) {
      unawaited(
        cancelToken?.whenCancel.then((_) {
          if (!pendingDownload!.isCompleted) {
            pendingDownload!.completeError(
              const PackDownloadException('cancelled', isCancelled: true),
            );
          }
        }),
      );
      await pendingDownload!.future;
    }
    onProgress(1.0);
  }

  @override
  void dispose() {}
}

class _FakeSpeechRuntime implements SpeechRuntime {
  StreamController<DictationUpdate>? controller;

  @override
  bool get isNativeLinked => false;

  @override
  int get apiVersion => 10;

  @override
  String get runtimeLabel => 'Fake';

  @override
  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required EngineSettings settings,
  }) {
    stop();
    controller = StreamController<DictationUpdate>();
    return controller!.stream;
  }

  @override
  void stop() {
    if (controller != null && !controller!.isClosed) {
      unawaited(controller!.close());
    }
    controller = null;
  }

  @override
  void dispose() {
    unawaited(controller?.close());
    controller = null;
  }
}

void main() {
  group('OverlayViewModel', () {
    test('reports error when native startOverlay returns false', () async {
      final platform = _FakeOverlayPlatform()..nextStartResult = false;
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      await container.read(overlayVmProvider.notifier).setEnabled(true);
      final state = container.read(overlayVmProvider);
      expect(state.mode, OverlayMode.off);
      expect(state.errorMessage, isNotNull);
    });

    test('serializes rapid enable/disable toggles and stops stale zombie overlay', () async {
      final platform = _FakeOverlayPlatform()..pendingStart = Completer<bool>();
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      final enableFuture =
          container.read(overlayVmProvider.notifier).setEnabled(true);
      final disableFuture =
          container.read(overlayVmProvider.notifier).setEnabled(false);

      platform.pendingStart!.complete(true);
      await Future.wait([enableFuture, disableFuture]);

      expect(container.read(overlayVmProvider).mode, OverlayMode.off);
      // One stop from setEnabled(false), plus one stop cleaning up the zombie start!
      expect(platform.stopCalls, greaterThanOrEqualTo(2));
    });

    test('stops native overlay when switching to simulator mode', () async {
      final platform = _FakeOverlayPlatform();
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      await container.read(overlayVmProvider.notifier).setEnabled(true);
      expect(container.read(overlayVmProvider).mode, OverlayMode.systemOverlay);

      container.read(overlayVmProvider.notifier).setSimulatorVisible(true);
      expect(container.read(overlayVmProvider).mode, OverlayMode.simulator);
      expect(platform.stopCalls, 1);
    });
  });

  group('PacksViewModel', () {
    test('cancels in-flight download on removePack so it cannot resurrect', () async {
      final downloader = _FakePackDownloader()..pendingDownload = Completer<void>();
      final platform = _FakeOverlayPlatform();
      final container = ProviderContainer(
        overrides: [
          packDownloadServiceProvider.overrideWithValue(downloader),
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      final dl = container.read(packsVmProvider.notifier).downloadPack('ar');
      await Future<void>.delayed(Duration.zero);
      expect(container.read(packsVmProvider).isDownloading('ar'), isTrue);

      container.read(packsVmProvider.notifier).removePack('ar');
      await dl;

      expect(container.read(packsVmProvider).isInstalled('ar'), isFalse);
      expect(container.read(packsVmProvider).isDownloading('ar'), isFalse);
    });

    test('refuses to remove preloaded pack', () async {
      final container = ProviderContainer(
        overrides: [
          packDownloadServiceProvider.overrideWithValue(_FakePackDownloader()),
          overlayPlatformServiceProvider.overrideWithValue(_FakeOverlayPlatform()),
        ],
      );
      addTearDown(container.dispose);

      container.read(packsVmProvider.notifier).removePack('en-ru-uk');
      expect(container.read(packsVmProvider).isInstalled('en-ru-uk'), isTrue);
    });
  });

  group('DictationViewModel', () {
    test('sends incremental non-duplicating deltas and keeps cross-session spacing', () async {
      final platform = _FakeOverlayPlatform();
      final runtime = _FakeSpeechRuntime();
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
          speechRuntimeProvider.overrideWithValue(runtime),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      final vm = container.read(dictationVmProvider.notifier);
      vm.start(injectIntoTarget: true, sendToPlatform: true);
      expect(platform.syncedRecordingStates, [true]);

      runtime.controller!.add(
        const DictationUpdate(
          audioLevel: 0.5,
          events: [
            TinyAsrCommitEvent([WordTimestamp(text: 'Hello', start: 0, end: 0.2)]),
          ],
        ),
      );
      runtime.controller!.add(
        const DictationUpdate(
          audioLevel: 0.4,
          events: [
            TinyAsrPartialEvent(open: [], tail: []), // no new commit -> no empty IPC
          ],
        ),
      );
      runtime.controller!.add(
        const DictationUpdate(
          audioLevel: 0.6,
          events: [
            TinyAsrCommitEvent([WordTimestamp(text: 'world.', start: 0.2, end: 0.5)]),
          ],
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(platform.injectedDeltas, ['Hello', ' world.']);
      expect(container.read(dictationVmProvider).committedText, 'Hello world.');
      expect(container.read(dictationVmProvider).injectedPreviewText, 'Hello world.');

      // Second session preserves space between "world." and "Next".
      vm.start(injectIntoTarget: true, sendToPlatform: false);
      runtime.controller!.add(
        const DictationUpdate(
          audioLevel: 0.5,
          events: [
            TinyAsrCommitEvent([WordTimestamp(text: 'Next', start: 0, end: 0.2)]),
          ],
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(dictationVmProvider).injectedPreviewText, 'Hello world. Next');
      // sendToPlatform: false prevents double-injection into in-app TextField!
      expect(platform.injectedDeltas, ['Hello', ' world.']);

      vm.stop();
      expect(container.read(dictationVmProvider).isListening, isFalse);
      expect(container.read(dictationVmProvider).lastSessionDurationMs, isNotNull);
      expect(platform.syncedRecordingStates.last, isFalse);
    });

    test('refuses dictation when active pack is not installed', () async {
      final platform = _FakeOverlayPlatform();
      final container = ProviderContainer(
        overrides: [
          packDownloadServiceProvider.overrideWithValue(_FakePackDownloader()..pendingDownload = Completer<void>()),
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      container.read(packsVmProvider.notifier).selectLanguage('ar');
      container.read(dictationVmProvider.notifier).start();
      expect(container.read(dictationVmProvider).isListening, isFalse);
      expect(container.read(dictationVmProvider).errorMessage, contains('Download'));
    });

    test('handles native overlay start/hidden/error events cleanly', () async {
      final platform = _FakeOverlayPlatform();
      final runtime = _FakeSpeechRuntime();
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
          speechRuntimeProvider.overrideWithValue(runtime),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      container.read(overlayVmProvider.notifier).setSimulatorVisible(true);
      container.read(dictationVmProvider); // subscribe
      platform.eventsController.add(const OverlayPlatformEvent(type: 'start'));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(dictationVmProvider).isListening, isTrue);

      platform.eventsController.add(
        const OverlayPlatformEvent(type: 'error', message: 'Mic revoked'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(dictationVmProvider).isListening, isFalse);
      expect(container.read(overlayVmProvider).mode, OverlayMode.off);
      expect(container.read(overlayVmProvider).errorMessage, 'Mic revoked');
    });
  });

  group('PermissionsViewModel & SettingsViewModel', () {
    test('refreshes permissions and pushes live overlay config updates', () async {
      final platform = _FakeOverlayPlatform();
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      await container.read(permissionsVmProvider.notifier).refresh();
      expect(container.read(permissionsVmProvider).microphone, isTrue);

      container.read(settingsVmProvider.notifier).setBubbleSize(70);
      expect(platform.updatedConfigs, isNotEmpty);
      expect(platform.updatedConfigs.last.sizeDp, 70);
    });
  });
}
