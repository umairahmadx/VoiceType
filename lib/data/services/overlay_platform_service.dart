import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/app_states.dart';

abstract interface class OverlayPlatformService {
  bool get supportsSystemOverlay;
  Future<PermissionStatusState> checkPermissions();
  Future<bool> requestPermission(PermissionKey key);
  Future<bool> startOverlay({
    required OverlayConfig config,
    required String languageCode,
  });
  Future<void> updateOverlayConfig({
    required OverlayConfig config,
    required String languageCode,
  });
  Future<void> syncRecordingState({required bool isRecording});
  Future<void> stopOverlay();
  Future<bool> injectTextDelta({
    required String delta,
    required bool autoPasteFallback,
    required bool usesSpaces,
  });
  Stream<OverlayPlatformEvent> overlayEvents();
}

/// Real `MethodChannel` + `EventChannel` implementation talking to
/// `MainActivity.kt`, `FloatingMicService.kt`, and `VoiceTypeAccessibilityService.kt`.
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
        accessibility: result?['accessibility'] as bool? ?? false,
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
  Future<void> syncRecordingState({required bool isRecording}) async {
    if (!supportsSystemOverlay) return;
    try {
      await _channel.invokeMethod<void>(
        'syncRecordingState',
        {'isRecording': isRecording},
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
  Future<bool> injectTextDelta({
    required String delta,
    required bool autoPasteFallback,
    required bool usesSpaces,
  }) async {
    if (delta.isEmpty) return true;
    if (!supportsSystemOverlay) return true;
    try {
      final injected = await _channel.invokeMethod<bool>(
        'injectTextDelta',
        {
          'delta': delta,
          'autoPasteFallback': autoPasteFallback,
          'usesSpaces': usesSpaces,
        },
      );
      return injected ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Stream<OverlayPlatformEvent> overlayEvents() {
    if (!supportsSystemOverlay) return const Stream.empty();
    return _events.receiveBroadcastStream().map((raw) {
      if (raw is Map) {
        return OverlayPlatformEvent(
          type: raw['event']?.toString() ?? 'unknown',
          languageCode: raw['language']?.toString(),
          message: raw['message']?.toString(),
        );
      }
      return const OverlayPlatformEvent(type: 'unknown');
    }).handleError((Object _) {
      // Prevent unhandled stream errors from crashing the UI isolate.
    });
  }
}
