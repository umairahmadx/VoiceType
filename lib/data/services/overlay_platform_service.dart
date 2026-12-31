import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/app_states.dart';

abstract interface class OverlayPlatformService {
  bool get supportsSystemOverlay;
  Future<PermissionStatusState> checkPermissions();
  Future<bool> requestPermission(PermissionKey key);
  Future<NativeEngineStatus> getNativeStatus();
  Future<String?> getModelsDirectory();
  Future<List<String>> listInstalledPacks();
  Future<bool> deletePackFiles(String packId);
  Future<void> saveEnginePrefs({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
  });
  Future<bool> startDictation({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
    required bool commitToTarget,
  });
  Future<void> stopDictation();
  Future<bool> openImePicker();
  Future<bool> startOverlay({
    required OverlayConfig config,
    required String languageCode,
  });
  Future<void> updateOverlayConfig({
    required OverlayConfig config,
    required String languageCode,
  });
  Future<void> stopOverlay();
  Stream<OverlayPlatformEvent> overlayEvents();
}

/// Real `MethodChannel` + `EventChannel` implementation talking to
/// `MainActivity.kt`, `TinyAsrEngineManager.kt`, `FloatingMicService.kt`, and
/// `VoiceTypeInputMethodService.kt`.
class MethodChannelOverlayPlatformService implements OverlayPlatformService {
  static const MethodChannel _channel = MethodChannel('dev.voicetype/overlay');
  static const EventChannel _events = EventChannel('dev.voicetype/events');

  @override
  bool get supportsSystemOverlay =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<PermissionStatusState> checkPermissions() async {
    if (!supportsSystemOverlay) {
      return const PermissionStatusState();
    }
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('checkPermissions');
      return PermissionStatusState(
        microphone: result?['microphone'] as bool? ?? false,
        overlay: result?['overlay'] as bool? ?? false,
        ime: result?['ime'] as bool? ?? false,
        notifications: result?['notifications'] as bool? ?? false,
      );
    } on MissingPluginException {
      return const PermissionStatusState();
    } on PlatformException {
      return const PermissionStatusState();
    }
  }

  @override
  Future<bool> requestPermission(PermissionKey key) async {
    if (!supportsSystemOverlay) return true;
    try {
      final granted = await _channel.invokeMethod<bool>(
        'requestPermission',
        {'permission': key.name},
      );
      return granted ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<NativeEngineStatus> getNativeStatus() async {
    if (!supportsSystemOverlay) {
      return const NativeEngineStatus(
        loaded: false,
        version: 0,
        error: 'Native TinyASR runs on Android (arm64-v8a).',
      );
    }
    try {
      final map =
          await _channel.invokeMapMethod<String, dynamic>('isNativeAvailable');
      return NativeEngineStatus(
        loaded: map?['loaded'] as bool? ?? false,
        version: (map?['version'] as num?)?.toInt() ?? 0,
        error: map?['error'] as String?,
      );
    } on Object catch (e) {
      return NativeEngineStatus(loaded: false, error: e.toString());
    }
  }

  @override
  Future<String?> getModelsDirectory() async {
    if (!supportsSystemOverlay) return null;
    try {
      return await _channel.invokeMethod<String>('getModelsDirectory');
    } on Object {
      return null;
    }
  }

  @override
  Future<List<String>> listInstalledPacks() async {
    if (!supportsSystemOverlay) return const [];
    try {
      final list =
          await _channel.invokeListMethod<String>('listInstalledPacks');
      return list ?? const [];
    } on Object {
      return const [];
    }
  }

  @override
  Future<bool> deletePackFiles(String packId) async {
    if (!supportsSystemOverlay) return true;
    try {
      final deleted = await _channel.invokeMethod<bool>(
        'deletePackFiles',
        {'packId': packId},
      );
      return deleted ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> saveEnginePrefs({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
  }) async {
    if (!supportsSystemOverlay) return;
    try {
      await _channel.invokeMethod<void>(
        'saveEnginePrefs',
        {
          'packId': packId,
          'languageCode': languageCode,
          'beamWidth': settings.beamWidth,
          'lowCpu': settings.lowCpuMode,
          'useTinyPar': settings.useTinyPar,
          'cpuThreads': settings.cpuThreads,
          'hinglishTransliterate': settings.hinglishTransliterate,
          'contextBiasing':
              settings.contextBiasing.trim().isEmpty ? null : settings.contextBiasing.trim(),
        },
      );
    } on Object {
      // Safe to ignore when platform channel is unavailable.
    }
  }

  @override
  Future<bool> startDictation({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
    required bool commitToTarget,
  }) async {
    if (!supportsSystemOverlay) return false;
    try {
      final started = await _channel.invokeMethod<bool>(
        'startDictation',
        {
          'packId': packId,
          'languageCode': languageCode,
          'beamWidth': settings.beamWidth,
          'lowCpu': settings.lowCpuMode,
          'useTinyPar': settings.useTinyPar,
          'cpuThreads': settings.cpuThreads,
          'hinglishTransliterate': settings.hinglishTransliterate,
          'contextBiasing':
              settings.contextBiasing.trim().isEmpty ? null : settings.contextBiasing.trim(),
          'commitToTarget': commitToTarget,
        },
      );
      return started ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> stopDictation() async {
    if (!supportsSystemOverlay) return;
    try {
      await _channel.invokeMethod<void>('stopDictation');
    } on Object {
      // Safe to ignore if engine is already idle.
    }
  }

  @override
  Future<bool> openImePicker() async {
    if (!supportsSystemOverlay) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('openImePicker');
      return ok ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> startOverlay({
    required OverlayConfig config,
    required String languageCode,
  }) async {
    if (!supportsSystemOverlay) return false;
    try {
      final started = await _channel.invokeMethod<bool>(
        'startOverlay',
        {
          'sizeDp': config.sizeDp,
          'opacity': config.opacity,
          'snapToEdge': config.snapToEdge,
          'languageCode': languageCode,
        },
      );
      return started ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> updateOverlayConfig({
    required OverlayConfig config,
    required String languageCode,
  }) async {
    if (!supportsSystemOverlay) return;
    try {
      await _channel.invokeMethod<void>(
        'updateOverlayConfig',
        {
          'sizeDp': config.sizeDp,
          'opacity': config.opacity,
          'snapToEdge': config.snapToEdge,
          'languageCode': languageCode,
        },
      );
    } on Object {
      // Service may not be running; safe to ignore.
    }
  }

  @override
  Future<void> stopOverlay() async {
    if (!supportsSystemOverlay) return;
    try {
      await _channel.invokeMethod<void>('stopOverlay');
    } on Object {
      // Service may already be stopped.
    }
  }

  @override
  Stream<OverlayPlatformEvent> overlayEvents() {
    if (!supportsSystemOverlay) return const Stream.empty();
    return _events.receiveBroadcastStream().map((raw) {
      if (raw is Map) {
        final rawLevel = raw['level'];
        return OverlayPlatformEvent(
          type: raw['event']?.toString() ?? 'unknown',
          languageCode: raw['language']?.toString(),
          message: raw['message']?.toString(),
          json: raw['json']?.toString(),
          audioLevel: rawLevel is num ? rawLevel.toDouble() : 0.0,
        );
      }
      return const OverlayPlatformEvent(type: 'unknown');
    }).handleError((Object _) {
      // Prevent unhandled stream errors from crashing the UI isolate.
    });
  }
}
