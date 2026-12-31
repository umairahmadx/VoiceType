import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';
import 'packs_vm.dart';
import 'providers.dart';
import 'settings_vm.dart';

/// Single source of truth for the Extension Flow Button overlay state.
///
/// On Android, ONLY `OverlayMode.systemOverlay` (`FloatingMicService`) is used
/// so there is never a duplicate in-app bubble that disappears on app switch.
class OverlayViewModel extends Notifier<OverlayStateModel> {
  int _transitionSeq = 0;

  @override
  OverlayStateModel build() => const OverlayStateModel();

  Future<void> setEnabled(bool enabled, {bool preferSystemOverlay = true}) async {
    final seq = ++_transitionSeq;
    final repo = ref.read(overlayRepositoryProvider);

    if (!enabled) {
      state = state.copyWith(isTransitioning: true, clearError: true);
      await repo.stopOverlay();
      if (!ref.mounted || seq != _transitionSeq) return;
      state = const OverlayStateModel(mode: OverlayMode.off);
      return;
    }

    state = state.copyWith(isTransitioning: true, clearError: true);
    if (repo.supportsSystemOverlay) {
      final config = ref.read(settingsVmProvider).overlay;
      final languageCode = ref.read(packsVmProvider).activeLanguageCode;
      final started = await repo.startOverlay(
        config: config,
        languageCode: languageCode,
      );
      if (!ref.mounted || seq != _transitionSeq) {
        if (started) {
          unawaited(repo.stopOverlay());
        }
        return;
      }
      if (started) {
        state = const OverlayStateModel(mode: OverlayMode.systemOverlay);
      } else {
        // Just-in-time permission prompt when overlay permission is missing.
        await repo.requestPermission(PermissionKey.overlay);
        if (!ref.mounted || seq != _transitionSeq) return;
        state = const OverlayStateModel(
          mode: OverlayMode.off,
          errorMessage: 'Enable "Display Over Other Apps" then toggle again.',
        );
      }
      return;
    }

    if (!ref.mounted || seq != _transitionSeq) return;
    state = OverlayStateModel(
      mode: preferSystemOverlay ? OverlayMode.off : OverlayMode.simulator,
      errorMessage: preferSystemOverlay
          ? 'System-wide floating bubble runs on Android.'
          : null,
    );
  }

  void setSimulatorVisible(bool visible) {
    final repo = ref.read(overlayRepositoryProvider);
    // On Android, never open a duplicate in-app simulator bubble.
    if (repo.supportsSystemOverlay) {
      unawaited(setEnabled(visible));
      return;
    }
    _transitionSeq++;
    if (visible) {
      state = const OverlayStateModel(mode: OverlayMode.simulator);
    } else {
      state = const OverlayStateModel(mode: OverlayMode.off);
    }
  }

  void markStoppedExternally({String? errorMessage}) {
    _transitionSeq++;
    state = OverlayStateModel(
      mode: OverlayMode.off,
      errorMessage: errorMessage,
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final overlayVmProvider =
    NotifierProvider<OverlayViewModel, OverlayStateModel>(
  OverlayViewModel.new,
);
