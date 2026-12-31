import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Deterministic architectural guardrails enforcing VoiceType's MVVM + Dio +
/// Riverpod layer boundaries on every test run and CI push.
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

    test('Legacy god-object AppController and print() statements are gone', () {
      expect(File('lib/models/app_state.dart').existsSync(), isFalse);
      for (final file in dartFilesIn('lib')) {
        final content = file.readAsStringSync();
        expect(
          RegExp(r'\bAppController\b').hasMatch(content),
          isFalse,
          reason: '${file.path} still references legacy AppController',
        );
        expect(
          RegExp(r'\bprint\s*\(').hasMatch(content),
          isFalse,
          reason: '${file.path} contains print()',
        );
      }
    });

    test('Android Kotlin services include safety guards against audit bugs', () {
      final acc = File(
        'android/app/src/main/kotlin/dev/voicetype/voicetype/VoiceTypeAccessibilityService.kt',
      ).readAsStringSync();
      expect(acc.contains('focused.isPassword'), isTrue);
      expect(acc.contains('focused.isEditable'), isTrue);
      expect(acc.contains('isShowingHintText'), isTrue);
      expect(acc.contains('ACTION_SET_SELECTION'), isTrue);
      expect(acc.contains('recycleNodeCompat'), isTrue);
      expect(acc.contains('recycleWindowCompat'), isTrue);
      expect(acc.contains('ComponentName'), isTrue);
      expect(acc.contains('hasPendingRestore'), isTrue);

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

      final mainAct = File(
        'android/app/src/main/kotlin/dev/voicetype/voicetype/MainActivity.kt',
      ).readAsStringSync();
      expect(mainAct.contains('Looper.getMainLooper()'), isTrue);
      expect(mainAct.contains('onRequestPermissionsResult'), isTrue);
      expect(mainAct.contains('cleanUpFlutterEngine'), isTrue);
      expect(mainAct.contains('FloatingMicService.isRunning'), isTrue);
      expect(mainAct.contains('myEventSink'), isTrue);
      expect(mainAct.contains('ActivityNotFoundException'), isTrue);
    });
  });
}
