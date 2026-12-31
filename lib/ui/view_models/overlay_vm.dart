import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';
import 'packs_vm.dart';
import 'providers.dart';
import 'settings_vm.dart';

/// Single source of truth for the Extension Flow Button overlay state.
///
/// Serializes rapid enable/disable transitions with a generation sequence so
/// out-of-order platform responses can never overwrite the latest user intent.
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
    if (preferSystemOverlay && repo.supportsSystemOverlay) {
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
        state = const OverlayStateModel(
          mode: OverlayMode.off,
          errorMessage:
              'Could not start system overlay. Check Display Over Other Apps permission.',
        );
      }
      return;
    }

    if (!ref.mounted || seq != _transitionSeq) return;
    state = const OverlayStateModel(mode: OverlayMode.simulator);
  }

  void setSimulatorVisible(bool visible) {
    _transitionSeq++;
    if (visible) {
      if (state.mode == OverlayMode.systemOverlay) {
        unawaited(ref.read(overlayRepositoryProvider).stopOverlay());
      }
      state = const OverlayStateModel(mode: OverlayMode.simulator);
    } else if (state.mode == OverlayMode.simulator) {
      state = const OverlayStateModel(mode: OverlayMode.off);
    } else {
      // Stop native overlay too so UI and service never desync.
      unawaited(setEnabled(false));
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
