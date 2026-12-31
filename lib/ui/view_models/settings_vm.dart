import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';
import '../../domain/tinyasr_catalog.dart';
import 'packs_vm.dart';
import 'providers.dart';

class SettingsViewModel extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setThemePreference(AppThemePreference preference) {
    state = state.copyWith(themePreference: preference);
  }

  void setHapticsEnabled(bool value) {
    state = state.copyWith(hapticsEnabled: value);
  }

  void setAutoDetectLanguage(bool value) {
    final next = state.engine.copyWith(autoDetectLanguage: value);
    state = state.copyWith(engine: next);
    _pushEnginePrefs(next);
  }

  void setUseTinyPar(bool value) {
    final next = state.engine.copyWith(useTinyPar: value);
    state = state.copyWith(engine: next);
    _pushEnginePrefs(next);
  }

  void setLowCpuMode(bool value) {
    final next = state.engine.copyWith(lowCpuMode: value);
    state = state.copyWith(engine: next);
    _pushEnginePrefs(next);
  }

  void setBeamWidth(int value) {
    final next = state.engine.copyWith(beamWidth: value);
    state = state.copyWith(engine: next);
    _pushEnginePrefs(next);
  }

  void setCpuThreads(int value) {
    final next = state.engine.copyWith(cpuThreads: value);
    state = state.copyWith(engine: next);
    _pushEnginePrefs(next);
  }

  void setContextBiasing(String value) {
    final next = state.engine.copyWith(contextBiasing: value);
    state = state.copyWith(engine: next);
    _pushEnginePrefs(next);
  }

  void setHinglishTransliterate(bool value) {
    final next = state.engine.copyWith(hinglishTransliterate: value);
    state = state.copyWith(engine: next);
    _pushEnginePrefs(next);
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

  void _pushEnginePrefs(EngineSettings engine) {
    final langCode = ref.read(packsVmProvider).activeLanguageCode;
    final lang = TinyAsrCatalog.languageByCode(langCode);
    unawaited(
      ref.read(overlayRepositoryProvider).saveEnginePrefs(
            packId: lang.packId,
            languageCode: lang.effectiveEngineCode,
            settings: engine,
          ),
    );
  }

  void _pushOverlayConfig(OverlayConfig config) {
    final langCode = ref.read(packsVmProvider).activeLanguageCode;
    final lang = TinyAsrCatalog.languageByCode(langCode);
    unawaited(
      ref.read(overlayRepositoryProvider).updateOverlayConfig(
            config: config,
            languageCode: lang.effectiveEngineCode,
          ),
    );
  }
}

final settingsVmProvider = NotifierProvider<SettingsViewModel, AppSettings>(
  SettingsViewModel.new,
);
