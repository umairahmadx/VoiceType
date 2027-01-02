// Optional design preview. This file is not imported from the production app.
// Run with flutter run -d chrome -t tool/ui_preview.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voicetype/app.dart';
import 'package:voicetype/data/services/pack_download_service.dart';
import 'package:voicetype/data/services/tinyasr_runtime.dart';
import 'package:voicetype/domain/app_states.dart';
import 'package:voicetype/domain/language_pack.dart';
import 'package:voicetype/ui/view_models/dictation_vm.dart';
import 'package:voicetype/ui/view_models/navigation_vm.dart';
import 'package:voicetype/ui/view_models/packs_vm.dart';
import 'package:voicetype/ui/view_models/providers.dart';
import 'package:voicetype/ui/view_models/settings_vm.dart';

const _sample =
    'Kal ki meeting teen baje rakhte hain. Main updated invite bhej dunga. Tum bas time confirm kar dena.';
final _levels = _makeLevels();

List<double> _makeLevels() {
  final r = math.Random(16);
  const envelope = [
    .03,
    .13,
    .38,
    .52,
    .23,
    .035,
    .026,
    .3,
    .72,
    .87,
    .41,
    .12,
    .025,
    .16,
    .35,
    .63,
    .42,
    .12,
    .015,
    .02,
  ];
  return [
    for (var i = 0; i < 60; i++)
      math
          .pow(envelope[i ~/ 3] * (.43 + r.nextDouble() * .8), 1.5)
          .toDouble()
          .clamp(0.0, 1.0),
  ];
}

List<WordTimestamp> _words(String text, double duration) {
  final words = text.split(' ');
  return [
    for (var i = 0; i < words.length; i++)
      WordTimestamp(
        text: words[i],
        start: duration * i / words.length,
        end: duration * (i + .92) / words.length,
      ),
  ];
}

class _DemoPacks extends PacksViewModel {
  @override
  PacksState build() => const PacksState(
    activeLanguageCode: 'hi',
    installedPackIds: {'hi-mr-ur', 'en-ru-uk'},
    diskSynced: true,
  );
}

class _DemoDownloads implements PackDownloadService {
  @override
  Future<void> downloadPack({
    required String packId,
    required void Function(double) onProgress,
    CancelToken? cancelToken,
    String? modelsDirectory,
  }) async {
    for (var i = 1; i <= 25; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (cancelToken?.isCancelled == true) return;
      onProgress(i / 25);
    }
  }

  @override
  void dispose() {}
}

class _DemoDictation extends DictationViewModel {
  void seed() {
    for (final level in _levels) {
      state = DictationState(isListening: true, audioLevel: level);
    }
    state = DictationState(
      transcriptLanguageCode: 'hi',
      committedText: _sample,
      committedWords: _words(_sample, 12.8),
      lastSessionDurationMs: 12865,
    );
  }
}

class _DemoAudio implements SpeechRuntime {
  int _session = 0;
  @override
  bool get isNativeLinked => false;
  @override
  int get apiVersion => 0;
  @override
  String get runtimeLabel => 'UI preview · sample audio levels only';
  @override
  Future<NativeEngineStatus> refreshNativeStatus() async =>
      const NativeEngineStatus();
  @override
  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required EngineSettings settings,
    required bool commitToTarget,
  }) async* {
    final id = ++_session;
    final source = language.code == 'hi' && settings.hinglishTransliterate
        ? _sample
        : language.samplePhrase;
    final tokens = _words(source, 8.4);
    var committed = 0;
    for (var i = 0; i < 120; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 70));
      if (id != _session) return;
      final end = (tokens.length * (i + 1) / 120).ceil();
      final count = i == 119 ? end : end - 1;
      yield DictationUpdate(
        events: [
          if (count > committed)
            TinyAsrCommitEvent(tokens.sublist(committed, count)),
          TinyAsrPartialEvent(open: tokens.sublist(count, end), tail: const []),
        ],
        audioLevel: _levels[i % 60],
      );
      committed = count;
    }
  }

  @override
  void stop() => _session++;
  @override
  void dispose() => stop();
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final model = _DemoDictation();
  final c = ProviderContainer(
    overrides: [
      dictationVmProvider.overrideWith(() => model),
      packsVmProvider.overrideWith(_DemoPacks.new),
      speechRuntimeProvider.overrideWithValue(_DemoAudio()),
      packDownloadServiceProvider.overrideWithValue(_DemoDownloads()),
    ],
  );
  c.read(appStageVmProvider.notifier).completeOnboarding();
  c.read(settingsVmProvider.notifier)
    ..setThemePreference(AppThemePreference.dark)
    ..setHinglishTransliterate(true);
  runApp(UncontrolledProviderScope(container: c, child: const VoiceTypeApp()));
  WidgetsBinding.instance.addPostFrameCallback((_) => model.seed());
}
