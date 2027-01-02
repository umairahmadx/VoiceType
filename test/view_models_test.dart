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
  bool nextDictationResult = true;
  Completer<bool>? pendingStart;
  List<String> installedOnDisk = ['en-ru-uk'];
  final List<String> deletedPacks = [];
  final List<String> savedPrefsLangs = [];
  final List<OverlayConfig> updatedConfigs = [];
  final List<Map<String, Object?>> dictationStarts = [];
  int dictationStops = 0;
  int stopCalls = 0;
  int imePickerCalls = 0;

  final StreamController<OverlayPlatformEvent> eventsController =
      StreamController<OverlayPlatformEvent>.broadcast();

  @override
  Future<PermissionStatusState> checkPermissions() async =>
      const PermissionStatusState(microphone: true, overlay: true, ime: true);

  @override
  Future<bool> requestPermission(PermissionKey key) async => true;

  @override
  Future<NativeEngineStatus> getNativeStatus() async =>
      const NativeEngineStatus(loaded: true, version: 10);

  @override
  Future<String?> getModelsDirectory() async => '/data/user/0/app/tinyasr_models';

  @override
  Future<List<String>> listInstalledPacks() async => List.of(installedOnDisk);

  @override
  Future<bool> deletePackFiles(String packId) async {
    deletedPacks.add(packId);
    installedOnDisk.remove(packId);
    return true;
  }

  @override
  Future<void> saveEnginePrefs({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
  }) async {
    savedPrefsLangs.add('$packId:$languageCode:${settings.beamWidth}');
  }

  @override
  Future<bool> startDictation({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
    required bool commitToTarget,
  }) async {
    dictationStarts.add({
      'packId': packId,
      'languageCode': languageCode,
      'commitToTarget': commitToTarget,
    });
    return nextDictationResult;
  }

  @override
  Future<void> stopDictation() async {
    dictationStops++;
  }

  @override
  Future<bool> openImePicker() async {
    imePickerCalls++;
    return true;
  }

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
  Future<void> stopOverlay() async {
    stopCalls++;
  }

  @override
  Stream<OverlayPlatformEvent> overlayEvents() => eventsController.stream;

  Future<void> dispose() => eventsController.close();
}

class _FakePackDownloader implements PackDownloadService {
  Completer<void>? pendingDownload;
  String? lastModelsDir;

  @override
  Future<void> downloadPack({
    required String packId,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
    String? modelsDirectory,
  }) async {
    lastModelsDir = modelsDirectory;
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
  Future<NativeEngineStatus> refreshNativeStatus() async =>
      const NativeEngineStatus(loaded: false);

  @override
  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required EngineSettings settings,
    required bool commitToTarget,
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
      expect(platform.stopCalls, greaterThanOrEqualTo(2));
    });

    test('routes setSimulatorVisible to real system overlay on Android (no duplicate bubble)', () async {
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

      container.read(overlayVmProvider.notifier).setSimulatorVisible(true);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(overlayVmProvider).mode, OverlayMode.systemOverlay);

      container.read(overlayVmProvider.notifier).setSimulatorVisible(false);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(overlayVmProvider).mode, OverlayMode.off);
      expect(platform.stopCalls, 1);
    });
  });

  group('PacksViewModel', () {
    test('syncs installed packs strictly from Android disk and deletes real files', () async {
      final downloader = _FakePackDownloader();
      final platform = _FakeOverlayPlatform()..installedOnDisk = ['hi-mr-ur'];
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

      // Initially empty on Android before disk sync.
      expect(container.read(packsVmProvider).installedPackIds, isEmpty);

      await container.read(packsVmProvider.notifier).syncFromDisk();
      expect(container.read(packsVmProvider).isInstalled('hi-mr-ur'), isTrue);
      expect(container.read(packsVmProvider).isInstalled('en-ru-uk'), isFalse);

      container.read(packsVmProvider.notifier).removePack('hi-mr-ur');
      expect(platform.deletedPacks, ['hi-mr-ur']);
      expect(container.read(packsVmProvider).isInstalled('hi-mr-ur'), isFalse);
    });

    test('cancels in-flight download on removePack so it cannot resurrect', () async {
      final downloader = _FakePackDownloader()..pendingDownload = Completer<void>();
      final platform = _FakeOverlayPlatform()..installedOnDisk = [];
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
      expect(downloader.lastModelsDir, isNotNull);

      container.read(packsVmProvider.notifier).removePack('ar');
      await dl;

      expect(container.read(packsVmProvider).isInstalled('ar'), isFalse);
      expect(container.read(packsVmProvider).isDownloading('ar'), isFalse);
    });
  });

  group('DictationViewModel', () {
    test('drives real Android startDictation and parses native asr_events JSON live', () async {
      final platform = _FakeOverlayPlatform()..installedOnDisk = ['en-ru-uk'];
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      await container.read(packsVmProvider.notifier).syncFromDisk();
      final vm = container.read(dictationVmProvider.notifier);
      vm.start(injectIntoTarget: true, commitToTarget: false);
      await Future<void>.delayed(Duration.zero);

      expect(platform.dictationStarts.length, 1);
      expect(platform.dictationStarts.first['packId'], 'en-ru-uk');
      expect(platform.dictationStarts.first['commitToTarget'], isFalse);

      platform.eventsController.add(
        const OverlayPlatformEvent(
          type: 'asr_events',
          languageCode: 'en',
          audioLevel: 0.72,
          json:
              '[{"type":"commit","words":[{"text":"Real","start":0.1,"end":0.3},{"text":"audio.","start":0.3,"end":0.6}]}]',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final state = container.read(dictationVmProvider);
      expect(state.committedText, 'Real audio.');
      expect(state.transcriptLanguageCode, 'en');
      expect(state.audioLevel, closeTo(0.72, 0.001));

      platform.eventsController.add(
        const OverlayPlatformEvent(type: 'recording_stopped'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(dictationVmProvider).isListening, isFalse);
    });

    test('handles non-Android fake runtime stream with cross-session spacing', () async {
      final platform = _FakeOverlayPlatform()..supportsSystemOverlay = false;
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
      vm.start(injectIntoTarget: true);
      runtime.controller!.add(
        const DictationUpdate(
          audioLevel: 0.5,
          events: [
            TinyAsrCommitEvent([WordTimestamp(text: 'Hello', start: 0, end: 0.2)]),
          ],
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(dictationVmProvider).committedText, 'Hello');

      vm.start(injectIntoTarget: true);
      runtime.controller!.add(
        const DictationUpdate(
          audioLevel: 0.6,
          events: [
            TinyAsrCommitEvent([WordTimestamp(text: 'world.', start: 0, end: 0.3)]),
          ],
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(dictationVmProvider).injectedPreviewText,
        'Hello world.',
      );
    });

    test('refuses dictation when active pack is not downloaded', () async {
      final platform = _FakeOverlayPlatform()..installedOnDisk = [];
      final container = ProviderContainer(
        overrides: [
          overlayPlatformServiceProvider.overrideWithValue(platform),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await platform.dispose();
      });

      container.read(dictationVmProvider.notifier).start();
      expect(container.read(dictationVmProvider).isListening, isFalse);
      expect(container.read(dictationVmProvider).errorMessage, contains('Download'));
    });

    test('handles native error and hidden events cleanly', () async {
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
      container.read(dictationVmProvider); // subscribe
      platform.eventsController.add(
        const OverlayPlatformEvent(
          type: 'error',
          message: 'Display over other apps permission revoked.',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(container.read(dictationVmProvider).isListening, isFalse);
      expect(container.read(overlayVmProvider).mode, OverlayMode.off);
      expect(
        container.read(overlayVmProvider).errorMessage,
        contains('permission revoked'),
      );
    });
  });

  group('PermissionsViewModel & SettingsViewModel', () {
    test('refreshes IME permissions, opens IME picker, and syncs engine prefs', () async {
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
      expect(container.read(permissionsVmProvider).ime, isTrue);
      await container.read(permissionsVmProvider.notifier).openImePicker();
      expect(platform.imePickerCalls, 1);

      container.read(settingsVmProvider.notifier).setBubbleSize(70);
      expect(platform.updatedConfigs, isNotEmpty);
      expect(platform.updatedConfigs.last.sizeDp, 70);

      container.read(settingsVmProvider.notifier).setBeamWidth(1);
      expect(platform.savedPrefsLangs.last, contains(':1'));
    });
  });
}
