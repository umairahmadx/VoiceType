import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/pack_download_service.dart';
import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import 'providers.dart';
import 'settings_vm.dart';

class PacksViewModel extends Notifier<PacksState> {
  final Map<String, int> _downloadSeq = {};

  @override
  PacksState build() {
    final supportsNative = ref.read(overlayRepositoryProvider).supportsSystemOverlay;
    return PacksState(
      // On Android, start strictly from what is actually on disk (populated via
      // syncFromDisk). On Web/desktop preview tests, show default catalog pack.
      installedPackIds:
          supportsNative ? const <String>{} : TinyAsrCatalog.preloadedPackIds,
      activeLanguageCode: TinyAsrCatalog.defaultLanguageCode,
      diskSynced: !supportsNative,
    );
  }

  Future<void> syncFromDisk() async {
    final overlayRepo = ref.read(overlayRepositoryProvider);
    if (!overlayRepo.supportsSystemOverlay) return;
    final installed = await overlayRepo.listInstalledPacks();
    if (!ref.mounted) return;
    state = state.copyWith(
      installedPackIds: installed.toSet(),
      diskSynced: true,
    );
    _syncEnginePrefs();
  }

  double get totalInstalledMiB {
    if (state.installedPackIds.isEmpty) return 0.0;
    var total = TinyAsrCatalog.sileroVadSizeMiB;
    for (final id in state.installedPackIds) {
      final pack = TinyAsrCatalog.packByIdOrNull(id);
      if (pack != null) total += pack.sizeMiB;
    }
    return total;
  }

  SupportedLanguage get activeLanguage =>
      TinyAsrCatalog.languageByCode(state.activeLanguageCode);

  void selectLanguage(String code) {
    final language = TinyAsrCatalog.languageByCodeOrNull(code);
    if (language == null) return;
    state = state.copyWith(activeLanguageCode: language.code);
    _syncEnginePrefs();
    unawaited(
      ref.read(overlayRepositoryProvider).updateOverlayConfig(
            config: ref.read(settingsVmProvider).overlay,
            languageCode: language.code,
          ),
    );
  }

  Future<void> downloadPack(String packId) async {
    if (TinyAsrCatalog.packByIdOrNull(packId) == null) {
      state = state.copyWith(
        downloadErrors: {
          ...state.downloadErrors,
          packId: 'Unknown language pack: $packId',
        },
      );
      return;
    }
    if (state.isInstalled(packId) || state.isDownloading(packId)) return;

    final seq = (_downloadSeq[packId] ?? 0) + 1;
    _downloadSeq[packId] = seq;

    final nextErrors = Map<String, String>.from(state.downloadErrors)
      ..remove(packId);
    state = state.copyWith(
      downloadProgress: {...state.downloadProgress, packId: 0.02},
      downloadErrors: nextErrors,
    );

    final overlayRepo = ref.read(overlayRepositoryProvider);
    final modelsDir = overlayRepo.supportsSystemOverlay
        ? await overlayRepo.getModelsDirectory()
        : null;
    if (!ref.mounted || _downloadSeq[packId] != seq) return;

    if (overlayRepo.supportsSystemOverlay && modelsDir == null) {
      final updatedProgress = Map<String, double>.from(state.downloadProgress)
        ..remove(packId);
      state = state.copyWith(
        downloadProgress: updatedProgress,
        downloadErrors: {
          ...state.downloadErrors,
          packId: 'Could not access app storage for TinyASR models.',
        },
      );
      return;
    }

    final repo = ref.read(packRepositoryProvider);
    try {
      final completed = await repo.downloadPack(
        packId: packId,
        modelsDirectory: modelsDir,
        onProgress: (progress) {
          if (!ref.mounted || _downloadSeq[packId] != seq) return;
          if (!state.downloadProgress.containsKey(packId)) return;
          state = state.copyWith(
            downloadProgress: {
              ...state.downloadProgress,
              packId: progress.clamp(0.0, 1.0),
            },
          );
        },
      );
      if (!ref.mounted || _downloadSeq[packId] != seq) return;
      final updatedProgress = Map<String, double>.from(state.downloadProgress)
        ..remove(packId);
      if (completed) {
        final nextInstalled = overlayRepo.supportsSystemOverlay
            ? (await overlayRepo.listInstalledPacks()).toSet()
            : {...state.installedPackIds, packId};
        if (!ref.mounted || _downloadSeq[packId] != seq) return;
        state = state.copyWith(
          installedPackIds: nextInstalled,
          downloadProgress: updatedProgress,
          diskSynced: true,
        );
        _syncEnginePrefs();
      } else {
        state = state.copyWith(downloadProgress: updatedProgress);
      }
    } on PackDownloadException catch (error) {
      if (!ref.mounted || _downloadSeq[packId] != seq) return;
      final updatedProgress = Map<String, double>.from(state.downloadProgress)
        ..remove(packId);
      final updatedErrors = Map<String, String>.from(state.downloadErrors);
      if (!error.isCancelled) {
        updatedErrors[packId] = error.message;
      }
      state = state.copyWith(
        downloadProgress: updatedProgress,
        downloadErrors: updatedErrors,
      );
    } on Object catch (error) {
      if (!ref.mounted || _downloadSeq[packId] != seq) return;
      final updatedProgress = Map<String, double>.from(state.downloadProgress)
        ..remove(packId);
      state = state.copyWith(
        downloadProgress: updatedProgress,
        downloadErrors: {...state.downloadErrors, packId: error.toString()},
      );
    }
  }

  void cancelDownload(String packId) {
    _downloadSeq[packId] = (_downloadSeq[packId] ?? 0) + 1;
    ref.read(packRepositoryProvider).cancelDownload(packId);
    final updatedProgress = Map<String, double>.from(state.downloadProgress)
      ..remove(packId);
    state = state.copyWith(downloadProgress: updatedProgress);
  }

  void removePack(String packId) {
    final repo = ref.read(packRepositoryProvider);
    final overlayRepo = ref.read(overlayRepositoryProvider);
    final diskBacked = overlayRepo.supportsSystemOverlay;
    if (!repo.canRemove(packId, diskBacked: diskBacked)) return;

    _downloadSeq[packId] = (_downloadSeq[packId] ?? 0) + 1;
    repo.cancelDownload(packId);
    if (diskBacked) {
      unawaited(overlayRepo.deletePackFiles(packId));
    }

    final updatedInstalled = Set<String>.from(state.installedPackIds)
      ..remove(packId);
    final updatedProgress = Map<String, double>.from(state.downloadProgress)
      ..remove(packId);
    final updatedErrors = Map<String, String>.from(state.downloadErrors)
      ..remove(packId);

    final prevLanguage = state.activeLanguageCode;
    var nextLanguage = prevLanguage;
    final activeLang = TinyAsrCatalog.languageByCodeOrNull(nextLanguage);
    if (activeLang == null || activeLang.packId == packId) {
      nextLanguage = TinyAsrCatalog.defaultLanguageCode;
    }

    state = state.copyWith(
      installedPackIds: updatedInstalled,
      downloadProgress: updatedProgress,
      downloadErrors: updatedErrors,
      activeLanguageCode: nextLanguage,
    );

    _syncEnginePrefs();
    if (nextLanguage != prevLanguage) {
      unawaited(
        overlayRepo.updateOverlayConfig(
          config: ref.read(settingsVmProvider).overlay,
          languageCode: nextLanguage,
        ),
      );
    }
  }

  void _syncEnginePrefs() {
    final overlayRepo = ref.read(overlayRepositoryProvider);
    if (!overlayRepo.supportsSystemOverlay) return;
    final lang = TinyAsrCatalog.languageByCode(state.activeLanguageCode);
    unawaited(
      overlayRepo.saveEnginePrefs(
        packId: lang.packId,
        languageCode: lang.effectiveEngineCode,
        settings: ref.read(settingsVmProvider).engine,
      ),
    );
  }
}

final packsVmProvider = NotifierProvider<PacksViewModel, PacksState>(
  PacksViewModel.new,
);
