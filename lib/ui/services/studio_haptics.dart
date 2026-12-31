import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Tactile feedback helper using standard OS `HapticFeedback` APIs.
///
/// Zero extra plugins or `VIBRATE` permission needed; automatically respects
/// the user's system "Touch feedback" toggle, the in-app haptics setting, and
/// safely no-ops when no `ServicesBinding` is initialized (e.g. unit tests).
class StudioHaptics {
  StudioHaptics._();

  static void _trigger(Future<void> Function() action) {
    try {
      // Avoids binding assertions in pure-Dart unit tests without a UI binding.
      WidgetsBinding.instance;
      unawaited(action().catchError((Object _) {}));
    } on Object {
      // Safe no-op on environments without ServicesBinding.
    }
  }

  static void startRecording({required bool enabled}) {
    if (!enabled) return;
    _trigger(HapticFeedback.mediumImpact);
  }

  static void stopRecording({required bool enabled}) {
    if (!enabled) return;
    _trigger(HapticFeedback.lightImpact);
  }

  static void tick({required bool enabled}) {
    if (!enabled) return;
    _trigger(HapticFeedback.selectionClick);
  }

  static void success({required bool enabled}) {
    if (!enabled) return;
    _trigger(HapticFeedback.mediumImpact);
  }

  static void error({required bool enabled}) {
    if (!enabled) return;
    _trigger(HapticFeedback.heavyImpact);
  }
}
