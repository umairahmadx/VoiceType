import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';
import 'packs_vm.dart';
import 'providers.dart';

class SettingsViewModel extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setThemePreference(AppThemePreference preference) {
    state = state.copyWith(themePreference: preference);
  }

  void setAutoDetectLanguage(bool value) {
    state = state.copyWith(
      engine: state.engine.copyWith(autoDetectLanguage: value),
    );
  }

  void setUseTinyPar(bool value) {
    state = state.copyWith(engine: state.engine.copyWith(useTinyPar: value));
  }

  void setLowCpuMode(bool value) {
    state = state.copyWith(engine: state.engine.copyWith(lowCpuMode: value));
  }

  void setBeamWidth(int value) {
    state = state.copyWith(engine: state.engine.copyWith(beamWidth: value));
  }

  void setCpuThreads(int value) {
    state = state.copyWith(engine: state.engine.copyWith(cpuThreads: value));
  }

  void setContextBiasing(String value) {
    state = state.copyWith(
      engine: state.engine.copyWith(contextBiasing: value),
    );
  }

  void setBubbleSize(double value) {
    final next = state.overlay.copyWith(sizeDp: value);
    state = state.copyWith(overlay: next);
    _pushOverlayConfig(next);
  }

  void setBubbleOpacity(double value) {
    final next = state.overlay.copyWith(opacity: value);
    state = state.copyWith(overlay: next);
    _pushOverlayConfig(next);
  }

  void setBubbleSnapToEdge(bool value) {
    final next = state.overlay.copyWith(snapToEdge: value);
    state = state.copyWith(overlay: next);
    _pushOverlayConfig(next);
  }

  void setAutoPasteFallback(bool value) {
    final next = state.overlay.copyWith(autoPasteFallback: value);
    state = state.copyWith(overlay: next);
  }

  void _pushOverlayConfig(OverlayConfig config) {
    final languageCode = ref.read(packsVmProvider).activeLanguageCode;
    unawaited(
      ref.read(overlayRepositoryProvider).updateOverlayConfig(
            config: config,
            languageCode: languageCode,
          ),
    );
  }
}

final settingsVmProvider = NotifierProvider<SettingsViewModel, AppSettings>(
  SettingsViewModel.new,
);
