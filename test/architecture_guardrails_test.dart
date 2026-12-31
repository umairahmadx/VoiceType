import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Deterministic architectural guardrails enforcing VoiceType's MVVM + Dio +
/// Riverpod layer boundaries, zero simulation, and Play-Protect-safe IME on
/// every test run and CI push.
void main() {
  final directivePattern =
      RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

  List<File> dartFilesIn(String dirPath) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) return const [];
    return dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
  }

  List<String> importsOf(File file) {
    final text = file.readAsStringSync();
    return [
      for (final match in directivePattern.allMatches(text)) match.group(1)!,
    ];
  }

  group('MVVM architecture guardrails', () {
    test('Domain layer stays pure (no Flutter, Riverpod, Dio, FFI, or Data/UI)', () {
      for (final file in dartFilesIn('lib/domain')) {
        for (final uri in importsOf(file)) {
          expect(
            uri.startsWith('package:flutter') ||
                uri.startsWith('package:material_ui') ||
                uri.startsWith('package:flutter_riverpod') ||
                uri.startsWith('package:dio') ||
                uri.startsWith('dart:ffi') ||
                uri.contains('/data/') ||
                uri.contains('/ui/'),
            isFalse,
            reason: '${file.path} violates Domain purity by importing "$uri"',
          );
        }
      }
    });

    test('Data layer never imports UI or Riverpod', () {
      for (final file in dartFilesIn('lib/data')) {
        for (final uri in importsOf(file)) {
          expect(
            uri.startsWith('package:material_ui') ||
                uri.startsWith('package:flutter_riverpod') ||
                uri.contains('/ui/'),
            isFalse,
            reason: '${file.path} violates Data boundary by importing "$uri"',
          );
        }
      }
    });

    test('ViewModels never import material_ui widgets, views, dio, or dart:ffi', () {
      for (final file in dartFilesIn('lib/ui/view_models')) {
        for (final uri in importsOf(file)) {
          expect(
            uri.startsWith('package:material_ui') ||
                uri.startsWith('package:dio') ||
                uri.startsWith('dart:ffi') ||
                uri.contains('/views/') ||
                uri.contains('/widgets/'),
            isFalse,
            reason:
                '${file.path} violates ViewModel boundary by importing "$uri"',
          );
        }
      }
    });

    test('Views and widgets never import data layer, dio, dart:ffi, or MethodChannel directly', () {
      final uiFiles = [
        ...dartFilesIn('lib/ui/views'),
        ...dartFilesIn('lib/ui/widgets'),
      ];
      for (final file in uiFiles) {
        final content = file.readAsStringSync();
        for (final uri in importsOf(file)) {
          expect(
            uri.contains('/data/') ||
                uri.startsWith('package:dio') ||
                uri.startsWith('dart:ffi'),
            isFalse,
            reason: '${file.path} violates View boundary by importing "$uri"',
          );
        }
        expect(
          content.contains('MethodChannel(') || content.contains('EventChannel('),
          isFalse,
          reason: '${file.path} must not construct platform channels in UI code',
        );
      }
    });

    test('Legacy god-object, preview simulation, and print() statements are gone', () {
      expect(File('lib/models/app_state.dart').existsSync(), isFalse);
      for (final file in dartFilesIn('lib')) {
        final content = file.readAsStringSync();
        expect(
          RegExp(r'\bAppController\b').hasMatch(content),
          isFalse,
          reason: '${file.path} still references legacy AppController',
        );
        expect(
          RegExp(r'\bTinyAsrPreviewRuntime\b').hasMatch(content),
          isFalse,
          reason: '${file.path} still references simulation runtime',
        );
        expect(
          RegExp(r'\bprint\s*\(').hasMatch(content),
          isFalse,
          reason: '${file.path} contains print()',
        );
      }
    });

    test('Android manifest removes BIND_ACCESSIBILITY_SERVICE and declares Voice IME', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest.contains('BIND_ACCESSIBILITY_SERVICE'), isFalse);
      expect(manifest.contains('VoiceTypeAccessibilityService'), isFalse);
      expect(manifest.contains('BIND_INPUT_METHOD'), isTrue);
      expect(manifest.contains('VoiceTypeInputMethodService'), isTrue);
      expect(manifest.contains('FloatingMicService'), isTrue);
      expect(
        File('android/app/src/main/kotlin/dev/voicetype/voicetype/VoiceTypeAccessibilityService.kt')
            .existsSync(),
        isFalse,
      );
    });

    test('Android Kotlin & JNI engine files include safety & real-ASR guards', () {
      final jni = File(
        'android/app/src/main/kotlin/dev/voicetype/voicetype/TinyAsrJni.kt',
      ).readAsStringSync();
      expect(jni.contains('tinyasr_jni'), isTrue);
      expect(jni.contains('nativeLoadModel'), isTrue);
      expect(jni.contains('nativeSessionPush'), isTrue);
      expect(jni.contains('nativeSessionFinish'), isTrue);

      final engine = File(
        'android/app/src/main/kotlin/dev/voicetype/voicetype/TinyAsrEngineManager.kt',
      ).readAsStringSync();
      expect(engine.contains('AudioRecord'), isTrue);
      expect(engine.contains('silero_vad.onnx'), isTrue);
      expect(engine.contains('nativePinToBigCores'), isTrue);
      expect(engine.contains('VoiceTypeInputMethodService.instance'), isTrue);

      final ime = File(
        'android/app/src/main/kotlin/dev/voicetype/voicetype/VoiceTypeInputMethodService.kt',
      ).readAsStringSync();
      expect(ime.contains('InputMethodService'), isTrue);
      expect(ime.contains('currentInputConnection?.commitText'), isTrue);

      final overlay = File(
        'android/app/src/main/kotlin/dev/voicetype/voicetype/FloatingMicService.kt',
      ).readAsStringSync();
      expect(overlay.contains('START_NOT_STICKY'), isTrue);
      expect(overlay.contains('FOREGROUND_SERVICE_TYPE_SPECIAL_USE'), isTrue);
      expect(overlay.contains('FOREGROUND_SERVICE_TYPE_MICROPHONE'), isTrue);
      expect(overlay.contains('onConfigurationChanged'), isTrue);
      expect(overlay.contains('scaledTouchSlop'), isTrue);
      expect(overlay.contains('ACTION_CANCEL'), isTrue);
      expect(overlay.contains('performClick()'), isTrue);
      expect(overlay.contains('currentWindowMetrics'), isTrue);
      expect(overlay.contains('BadTokenException'), isTrue);
      expect(overlay.contains('TinyAsrEngineManager'), isTrue);

      final mainAct = File(
        'android/app/src/main/kotlin/dev/voicetype/voicetype/MainActivity.kt',
      ).readAsStringSync();
      expect(mainAct.contains('Looper.getMainLooper()'), isTrue);
      expect(mainAct.contains('onRequestPermissionsResult'), isTrue);
      expect(mainAct.contains('cleanUpFlutterEngine'), isTrue);
      expect(mainAct.contains('FloatingMicService.isRunning'), isTrue);
      expect(mainAct.contains('myEventSink'), isTrue);
      expect(mainAct.contains('ActivityNotFoundException'), isTrue);
      expect(mainAct.contains('openImePicker'), isTrue);
      expect(mainAct.contains('startDictation'), isTrue);
    });
  });
}
