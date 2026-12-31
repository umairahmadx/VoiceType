import 'dart:async';
import 'dart:math';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/text_delta.dart';
import 'tinyasr_ffi.dart';

abstract interface class SpeechRuntime {
  bool get isNativeLinked;
  int get apiVersion;
  String get runtimeLabel;

  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required EngineSettings settings,
  });

  void stop();
  void dispose();
}

/// Leak-free streaming runtime isolating each session with a unique token so
/// cancelling an old session can never stop a newer session, and every
/// `StreamController` is guaranteed to close on `stop()` / `dispose()`.
class TinyAsrPreviewRuntime implements SpeechRuntime {
  TinyAsrPreviewRuntime({
    this.tickInterval = const Duration(milliseconds: 280),
  }) : _bindings = TinyAsrNativeBindings.tryLoad();

  final TinyAsrNativeBindings? _bindings;
  final Duration tickInterval;
  final Random _rng = Random();

  int _activeSessionId = 0;
  Timer? _activeTimer;
  StreamController<DictationUpdate>? _activeController;
  bool _disposed = false;

  @override
  bool get isNativeLinked => _bindings?.isAvailable ?? false;

  @override
  int get apiVersion => _bindings?.version() ?? 10;

  @override
  String get runtimeLabel => isNativeLinked
      ? 'Native FFI linked (API v$apiVersion · PCM capture pending)'
      : 'Preview Engine (offline UI simulation)';

  @override
  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required EngineSettings settings,
  }) {
    if (_disposed) {
      return const Stream.empty();
    }

    stop();
    final sessionId = ++_activeSessionId;
    _activeController = StreamController<DictationUpdate>();

    final tokens = tokenizePhrase(
      language.samplePhrase,
      usesSpaces: language.usesSpaces,
    );
    final committed = <WordTimestamp>[];
    var cursor = 0;
    var elapsed = 0.25;
    var sentLid = !settings.autoDetectLanguage;

    _activeController!.onCancel = () {
      _stopSessionIfActive(sessionId);
    };

    _activeTimer = Timer.periodic(tickInterval, (timer) {
      if (_disposed ||
          sessionId != _activeSessionId ||
          _activeController == null ||
          _activeController!.isClosed) {
        timer.cancel();
        return;
      }

      final events = <TinyAsrEvent>[];
      String? detectedCode;
      double? detectedProb;

      if (!sentLid) {
        sentLid = true;
        detectedCode = language.code;
        detectedProb = 0.94 + _rng.nextDouble() * 0.05;
      }

      if (cursor >= tokens.length) {
        _stopSessionIfActive(sessionId);
        return;
      }

      final wordText = tokens[cursor];
      final wordStart = elapsed;
      final wordEnd = elapsed + 0.26 + (wordText.length * 0.02);
      elapsed = wordEnd + 0.05;

      final tailPreview = (cursor + 1 < tokens.length)
          ? [
              WordTimestamp(
                text: tokens[cursor + 1],
                start: wordEnd + 0.04,
                end: wordEnd + 0.28,
              ),
            ]
          : const <WordTimestamp>[];

      events.add(
        TinyAsrPartialEvent(
          open: [WordTimestamp(text: wordText, start: wordStart, end: wordEnd)],
          tail: tailPreview,
        ),
      );

      final word = WordTimestamp(
        text: wordText,
        start: wordStart,
        end: wordEnd,
      );
      committed.add(word);
      events.add(TinyAsrCommitEvent([word]));

      final isLast = cursor == tokens.length - 1;
      if (isLast) {
        events.add(TinyAsrEouEvent(at: wordEnd, probability: 0.96));
        if (settings.useTinyPar && committed.length >= 6) {
          final splitIndex = (committed.length ~/ 2) - 1;
          final formatted = <WordTimestamp>[
            for (var i = 0; i < committed.length; i++) ...[
              committed[i],
              if (i == splitIndex)
                WordTimestamp(
                  text: '\n\n',
                  start: committed[i].end,
                  end: committed[i].end,
                ),
            ],
          ];
          events.add(TinyAsrReplaceEvent(formatted));
        }
      }

      _activeController!.add(
        DictationUpdate(
          events: events,
          audioLevel: isLast ? 0.08 : (0.25 + _rng.nextDouble() * 0.72),
          detectedLanguageCode: detectedCode,
          detectedConfidence: detectedProb,
        ),
      );

      cursor++;
      if (isLast) {
        _stopSessionIfActive(sessionId);
      }
    });

    return _activeController!.stream;
  }

  void _stopSessionIfActive(int sessionId) {
    if (sessionId != _activeSessionId) return;
    _activeTimer?.cancel();
    _activeTimer = null;
    if (_activeController != null && !_activeController!.isClosed) {
      unawaited(_activeController!.close());
    }
    _activeController = null;
  }

  @override
  void stop() {
    final currentId = _activeSessionId;
    _stopSessionIfActive(currentId);
    _activeSessionId++;
  }

  @override
  void dispose() {
    _disposed = true;
    _activeTimer?.cancel();
    _activeTimer = null;
    unawaited(_activeController?.close());
    _activeController = null;
    _activeSessionId++;
  }

  static List<String> tokenizePhrase(
    String text, {
    required bool usesSpaces,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const [];
    if (usesSpaces) {
      return trimmed.split(RegExp(r'\s+'));
    }
    final chunks = <String>[];
    final chars = trimmed.runes.toList();
    for (var i = 0; i < chars.length; i += 3) {
      final end = min(i + 3, chars.length);
      chunks.add(String.fromCharCodes(chars.sublist(i, end)));
    }
    return chunks;
  }
}

/// Helper re-exporting formatting utilities cleanly for tests/callers.
String formatTranscript(
  List<WordTimestamp> words, {
  required SupportedLanguage language,
}) {
  return ScriptTextFormatter.joinTokens(
    words,
    usesSpaces: language.usesSpaces,
  );
}
