import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/language_pack.dart';

/// Platform bridge for the Android Extension Flow Button (`FloatingMicService`
/// + `VoiceTypeAccessibilityService`).
///
/// On iOS, system-wide floating buttons over other apps are disallowed by the
/// OS sandbox; direct typing requires a Custom Keyboard Extension instead.
class OverlayBridge {
  OverlayBridge._();

  static const MethodChannel _channel = MethodChannel('dev.voicetype/overlay');
  static const EventChannel _events = EventChannel('dev.voicetype/events');

  static bool get supportsSystemOverlay =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<PermissionStatusState> checkPermissions() async {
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

  static Future<bool> requestPermission(PermissionKey key) async {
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

  static Future<bool> startFloatingButton({
    required double sizeDp,
    required double opacity,
    required bool snapToEdge,
    required String languageCode,
  }) async {
    if (!supportsSystemOverlay) return true;
    try {
      final started = await _channel.invokeMethod<bool>(
        'startOverlay',
        {
          'sizeDp': sizeDp,
          'opacity': opacity,
          'snapToEdge': snapToEdge,
          'languageCode': languageCode,
        },
      );
      return started ?? false;
    } on Object {
      return false;
    }
  }

  static Future<void> stopFloatingButton() async {
    if (!supportsSystemOverlay) return;
    try {
      await _channel.invokeMethod<void>('stopOverlay');
    } on Object {
      // Ignored on unsupported platforms / test harnesses.
    }
  }

  static Future<bool> injectText(String text, {bool autoPasteFallback = true}) async {
    if (!supportsSystemOverlay) return true;
    try {
      final injected = await _channel.invokeMethod<bool>(
        'injectText',
        {
          'text': text,
          'autoPasteFallback': autoPasteFallback,
        },
      );
      return injected ?? false;
    } on Object {
      return false;
    }
  }

  static Stream<Map<String, dynamic>> overlayEvents() {
    if (!supportsSystemOverlay) return const Stream.empty();
    return _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return event.map((k, v) => MapEntry(k.toString(), v));
      }
      return const <String, dynamic>{};
    });
  }
}
