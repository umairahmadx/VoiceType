import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/text_delta.dart';
import '../../domain/tinyasr_catalog.dart';
import 'overlay_vm.dart';
import 'packs_vm.dart';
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
      switch (event.type) {
        case 'start':
          start(injectIntoTarget: true, sendToPlatform: true);
        case 'stop':
          stop();
        case 'hidden':
          stop();
          ref.read(overlayVmProvider.notifier).markStoppedExternally();
        case 'error':
          final msg = event.message ?? 'Overlay service error.';
          stop();
          ref
              .read(overlayVmProvider.notifier)
              .markStoppedExternally(errorMessage: msg);
          state = state.copyWith(errorMessage: msg);
      }
    });

    // Stop active dictation immediately if its pack is removed.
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

  void toggle({bool injectIntoTarget = false, bool sendToPlatform = false}) {
    if (state.isListening) {
      stop();
    } else {
      start(
        injectIntoTarget: injectIntoTarget,
        sendToPlatform: sendToPlatform,
      );
    }
  }

  void start({bool injectIntoTarget = false, bool sendToPlatform = false}) {
    final packsState = ref.read(packsVmProvider);
    final language =
        TinyAsrCatalog.languageByCode(packsState.activeLanguageCode);
    if (!packsState.isInstalled(language.packId)) {
      state = state.copyWith(
        errorMessage:
            'Download the ${language.name} pack (${language.packId}) before dictating.',
      );
      unawaited(
        ref.read(overlayRepositoryProvider).syncRecordingState(
              isRecording: false,
            ),
      );
      return;
    }

    // Cancel any existing session directly without emitting an intermediate
    // isListening=false frame.
    final prevSub = _sessionSub;
    _sessionSub = null;
    if (prevSub != null) {
      unawaited(prevSub.cancel());
    }
    ref.read(speechRuntimeProvider).stop();

    final gen = ++_sessionGen;
    _deltaTracker.reset();
    _sessionStartedAt = DateTime.now();

    final settings = ref.read(settingsVmProvider);
    final runtime = ref.read(speechRuntimeProvider);
    final overlayRepo = ref.read(overlayRepositoryProvider);

    state = DictationState(
      isListening: true,
      audioLevel: 0.25,
      injectedPreviewText: state.injectedPreviewText,
    );

    unawaited(overlayRepo.syncRecordingState(isRecording: true));

    _sessionSub = runtime
        .startSession(language: language, settings: settings.engine)
        .listen(
      (update) {
        if (!ref.mounted || gen != _sessionGen) return;
        _handleUpdate(
          update,
          language: language,
          injectIntoTarget: injectIntoTarget,
          sendToPlatform: sendToPlatform,
          autoPasteFallback: settings.overlay.autoPasteFallback,
        );
      },
      onError: (Object error) {
        if (!ref.mounted || gen != _sessionGen) return;
        _finishSession(errorMessage: error.toString());
      },
      onDone: () {
        if (!ref.mounted || gen != _sessionGen) return;
        _finishSession();
      },
    );
  }

  void _handleUpdate(
    DictationUpdate update, {
    required SupportedLanguage language,
    required bool injectIntoTarget,
    required bool sendToPlatform,
    required bool autoPasteFallback,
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

    final committedText = ScriptTextFormatter.joinTokens(
      committedWords,
      usesSpaces: language.usesSpaces,
    );
    final partialText = ScriptTextFormatter.joinPartial(
      partialWords,
      existingCommitted: committedText,
      usesSpaces: language.usesSpaces,
    );

    var preview = state.injectedPreviewText;
    if (injectIntoTarget) {
      final delta = _deltaTracker.nextAppendDelta(committedText);
      if (delta != null && delta.isNotEmpty) {
        preview = ScriptTextFormatter.appendDelta(
          preview,
          delta,
          usesSpaces: language.usesSpaces,
        );
        if (sendToPlatform) {
          unawaited(
            ref.read(overlayRepositoryProvider).injectTextDelta(
                  delta: delta,
                  autoPasteFallback: autoPasteFallback,
                  usesSpaces: language.usesSpaces,
                ),
          );
        }
      }
    }

    state = state.copyWith(
      audioLevel: update.audioLevel,
      committedWords: committedWords,
      partialWords: partialWords,
      committedText: committedText,
      partialText: partialText,
      lastEouEvent: lastEou,
      detectedLanguageCode: detectedLang,
      detectedConfidence: detectedConf,
      injectedPreviewText: preview,
      clearError: true,
    );
  }

  void _finishSession({String? errorMessage}) {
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

    unawaited(
      ref.read(overlayRepositoryProvider).syncRecordingState(
            isRecording: false,
          ),
    );
  }

  void stop({bool notifyOverlay = true}) {
    _sessionGen++;
    final sub = _sessionSub;
    _sessionSub = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    ref.read(speechRuntimeProvider).stop();

    final startedAt = _sessionStartedAt;
    _sessionStartedAt = null;
    final durationMs = startedAt != null
        ? DateTime.now().difference(startedAt).inMilliseconds
        : state.lastSessionDurationMs;

    state = state.copyWith(
      isListening: false,
      audioLevel: 0.0,
      partialWords: const [],
      partialText: '',
      lastSessionDurationMs: durationMs,
    );

    if (notifyOverlay) {
      unawaited(
        ref.read(overlayRepositoryProvider).syncRecordingState(
              isRecording: false,
            ),
      );
    }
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
