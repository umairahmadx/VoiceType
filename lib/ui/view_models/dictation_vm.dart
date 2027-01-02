import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';
import '../../domain/hinglish_transliterator.dart';
import '../../domain/language_pack.dart';
import '../../domain/text_delta.dart';
import '../../domain/tinyasr_catalog.dart';
import '../../domain/tinyasr_event_parser.dart';
import '../services/studio_haptics.dart';
import 'overlay_vm.dart';
import 'packs_vm.dart';
import 'permissions_vm.dart';
import 'providers.dart';
import 'settings_vm.dart';

class DictationViewModel extends Notifier<DictationState> {
  StreamSubscription<DictationUpdate>? _sessionSub;
  StreamSubscription<OverlayPlatformEvent>? _overlayEventSub;
  final TextDeltaTracker _deltaTracker = TextDeltaTracker();
  DateTime? _sessionStartedAt;
  int _sessionGen = 0;

  @override
  DictationState build() {
    final overlayRepo = ref.read(overlayRepositoryProvider);
    _overlayEventSub = overlayRepo.overlayEvents().listen((event) {
      if (!ref.mounted) return;
      final packs = ref.read(packsVmProvider);
      final lang = TinyAsrCatalog.languageByCode(
        event.languageCode ?? packs.activeLanguageCode,
      );
      switch (event.type) {
        case 'recording_started':
          _deltaTracker.reset();
          _sessionStartedAt = DateTime.now();
          state = DictationState(
            isListening: true,
            audioLevel: 0.1,
            injectedPreviewText: state.injectedPreviewText,
          );
        case 'asr_events':
          final parsed = TinyAsrEventParser.parseJsonArray(event.json);
          _handleUpdate(
            DictationUpdate(
              events: parsed,
              audioLevel: event.audioLevel.clamp(0.0, 1.0),
            ),
            language: lang,
            injectIntoTarget: true,
          );
        case 'recording_stopped':
          _finishLocalState();
        case 'hidden':
          stop();
          ref.read(overlayVmProvider.notifier).markStoppedExternally();
        case 'error':
          final msg = event.message ?? 'TinyASR engine error.';
          StudioHaptics.error(
            enabled: ref.read(settingsVmProvider).hapticsEnabled,
          );
          _finishLocalState(errorMessage: msg);
          final lower = msg.toLowerCase();
          if (lower.contains('overlay') ||
              lower.contains('display over other apps') ||
              lower.contains('foreground service')) {
            ref
                .read(overlayVmProvider.notifier)
                .markStoppedExternally(errorMessage: msg);
          }
      }
    });

    // Stop active dictation immediately if its pack is removed or switched.
    ref.listen<PacksState>(packsVmProvider, (prev, next) {
      if (!state.isListening) return;
      final lang = TinyAsrCatalog.languageByCode(next.activeLanguageCode);
      if (prev != null &&
          (prev.activeLanguageCode != next.activeLanguageCode ||
              !next.isInstalled(lang.packId))) {
        stop();
      }
    });

    ref.onDispose(() {
      unawaited(_sessionSub?.cancel());
      _sessionSub = null;
      unawaited(_overlayEventSub?.cancel());
      _overlayEventSub = null;
    });

    return const DictationState();
  }

  void toggle({bool injectIntoTarget = false, bool commitToTarget = false}) {
    final haptics = ref.read(settingsVmProvider).hapticsEnabled;
    if (state.isListening) {
      StudioHaptics.stopRecording(enabled: haptics);
      stop();
    } else {
      StudioHaptics.startRecording(enabled: haptics);
      start(
        injectIntoTarget: injectIntoTarget,
        commitToTarget: commitToTarget,
      );
    }
  }

  void start({bool injectIntoTarget = false, bool commitToTarget = false}) {
    final packsState = ref.read(packsVmProvider);
    final language =
        TinyAsrCatalog.languageByCode(packsState.activeLanguageCode);
    final overlayRepo = ref.read(overlayRepositoryProvider);

    if (!packsState.isInstalled(language.packId)) {
      StudioHaptics.error(
        enabled: ref.read(settingsVmProvider).hapticsEnabled,
      );
      state = state.copyWith(
        errorMessage: 'Download ${language.name} pack first.',
      );
      return;
    }

    final settings = ref.read(settingsVmProvider);

    // Just-in-time microphone permission check on Android.
    if (overlayRepo.supportsSystemOverlay &&
        !ref.read(permissionsVmProvider).microphone) {
      unawaited(
        ref
            .read(permissionsVmProvider.notifier)
            .request(PermissionKey.microphone)
            .then((granted) {
          if (!ref.mounted || !granted) return;
          start(
            injectIntoTarget: injectIntoTarget,
            commitToTarget: commitToTarget,
          );
        }),
      );
      return;
    }

    // Android real native path: single EventChannel subscription in build()
    // receives recording_started -> asr_events -> recording_stopped cleanly.
    if (overlayRepo.supportsSystemOverlay) {
      _deltaTracker.reset();
      _sessionStartedAt = DateTime.now();
      state = DictationState(
        isListening: true,
        audioLevel: 0.08,
        injectedPreviewText: state.injectedPreviewText,
      );
      unawaited(
        overlayRepo
            .startDictation(
          packId: language.packId,
          languageCode: language.effectiveEngineCode,
          settings: settings.engine,
          commitToTarget: commitToTarget,
        )
            .then((started) {
          if (!ref.mounted) return;
          if (!started && state.isListening) {
            _finishLocalState(
              errorMessage: state.errorMessage ??
                  'Check mic permission and downloaded pack.',
            );
          }
        }),
      );
      return;
    }

    // Non-Android path (Web or unit tests injecting a fake SpeechRuntime).
    final prevSub = _sessionSub;
    _sessionSub = null;
    if (prevSub != null) {
      unawaited(prevSub.cancel());
    }
    ref.read(speechRuntimeProvider).stop();

    final gen = ++_sessionGen;
    _deltaTracker.reset();
    _sessionStartedAt = DateTime.now();

    final runtime = ref.read(speechRuntimeProvider);

    state = DictationState(
      isListening: true,
      audioLevel: 0.08,
      injectedPreviewText: state.injectedPreviewText,
    );

    _sessionSub = runtime
        .startSession(
      language: language,
      settings: settings.engine,
      commitToTarget: commitToTarget,
    )
        .listen(
      (update) {
        if (!ref.mounted || gen != _sessionGen) return;
        _handleUpdate(
          update,
          language: language,
          injectIntoTarget: injectIntoTarget,
        );
      },
      onError: (Object error) {
        if (!ref.mounted || gen != _sessionGen) return;
        _finishLocalState(errorMessage: error.toString());
      },
      onDone: () {
        if (!ref.mounted || gen != _sessionGen) return;
        _finishLocalState();
      },
    );
  }

  void _handleUpdate(
    DictationUpdate update, {
    required SupportedLanguage language,
    required bool injectIntoTarget,
  }) {
    var committedWords = List<WordTimestamp>.from(state.committedWords);
    var partialWords = state.partialWords;
    var lastEou = state.lastEouEvent;
    var detectedLang = state.detectedLanguageCode;
    var detectedConf = state.detectedConfidence;

    if (update.detectedLanguageCode != null) {
      detectedLang = update.detectedLanguageCode;
      detectedConf = update.detectedConfidence;
    }

    for (final event in update.events) {
      switch (event) {
        case TinyAsrPartialEvent(:final open, :final tail):
          partialWords = [...open, ...tail];
        case TinyAsrCommitEvent(:final words):
          committedWords.addAll(words);
        case TinyAsrReplaceEvent(:final words):
          committedWords = List<WordTimestamp>.from(words);
        case TinyAsrEouEvent():
          lastEou = event;
      }
    }

    final romanize = ref.read(settingsVmProvider).engine.hinglishTransliterate;
    final rawCommitted = ScriptTextFormatter.joinTokens(
      committedWords,
      usesSpaces: language.usesSpaces,
    );
    final rawPartial = ScriptTextFormatter.joinPartial(
      partialWords,
      existingCommitted: rawCommitted,
      usesSpaces: language.usesSpaces,
    );
    final committedText = romanize
        ? HinglishTransliterator.toHinglish(rawCommitted)
        : rawCommitted;
    final partialText = romanize
        ? HinglishTransliterator.toHinglish(rawPartial)
        : rawPartial;

    var preview = state.injectedPreviewText;
    if (injectIntoTarget) {
      final delta = _deltaTracker.nextAppendDelta(committedText);
      if (delta != null && delta.isNotEmpty) {
        preview = ScriptTextFormatter.appendDelta(
          preview,
          delta,
          usesSpaces: language.usesSpaces,
        );
      }
    }

    state = state.copyWith(
      audioLevel: update.audioLevel,
      committedWords: committedWords,
      partialWords: partialWords,
      transcriptLanguageCode: state.transcriptLanguageCode ?? language.code,
      committedText: committedText,
      partialText: partialText,
      lastEouEvent: lastEou,
      detectedLanguageCode: detectedLang,
      detectedConfidence: detectedConf,
      injectedPreviewText: preview,
      clearError: true,
    );
  }

  void _finishLocalState({String? errorMessage}) {
    final startedAt = _sessionStartedAt;
    _sessionStartedAt = null;
    final durationMs = startedAt != null
        ? DateTime.now().difference(startedAt).inMilliseconds
        : state.lastSessionDurationMs;
    _sessionSub = null;

    state = state.copyWith(
      isListening: false,
      audioLevel: 0.0,
      partialWords: const [],
      partialText: '',
      lastSessionDurationMs: durationMs,
      errorMessage: errorMessage,
      clearError: errorMessage == null,
    );
  }

  void stop() {
    _sessionGen++;
    final sub = _sessionSub;
    _sessionSub = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }

    final overlayRepo = ref.read(overlayRepositoryProvider);
    if (overlayRepo.supportsSystemOverlay) {
      unawaited(overlayRepo.stopDictation());
    } else {
      ref.read(speechRuntimeProvider).stop();
    }

    _finishLocalState();
  }

  void clearTranscript() {
    stop();
    _deltaTracker.reset();
    state = DictationState(injectedPreviewText: state.injectedPreviewText);
  }

  void clearInjectedPreview() {
    _deltaTracker.reset();
    state = state.copyWith(injectedPreviewText: '');
  }

  void setInjectedPreviewManually(String text) {
    state = state.copyWith(injectedPreviewText: text);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final dictationVmProvider =
    NotifierProvider<DictationViewModel, DictationState>(
  DictationViewModel.new,
);
