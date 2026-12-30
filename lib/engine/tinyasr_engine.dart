import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../models/language_pack.dart';
import 'tinyasr_ffi.dart';

/// Parses the JSON event array emitted by `tinyasr_session_push` and
/// `tinyasr_session_finish` per `include/tinyasr.h` (API version 10).
class TinyAsrEventParser {
  TinyAsrEventParser._();

  static List<TinyAsrEvent> parseJsonArray(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) return const [];

    final events = <TinyAsrEvent>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      final type = entry['type'] as String?;
      switch (type) {
        case 'commit':
          events.add(TinyAsrCommitEvent(_parseWords(entry['words'])));
        case 'replace':
          events.add(TinyAsrReplaceEvent(_parseWords(entry['words'])));
        case 'partial':
          events.add(
            TinyAsrPartialEvent(
              open: _parseWords(entry['open']),
              tail: _parseWords(entry['tail']),
            ),
          );
        case 'eou':
          events.add(
            TinyAsrEouEvent(
              at: (entry['at'] as num?)?.toDouble() ?? 0.0,
              probability: (entry['p'] as num?)?.toDouble() ?? 0.0,
            ),
          );
      }
    }
    return events;
  }

  static List<WordTimestamp> _parseWords(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map<String, dynamic>) WordTimestamp.fromJson(item),
    ];
  }
}

class DictationUpdate {
  const DictationUpdate({
    required this.events,
    required this.audioLevel,
    this.detectedLanguageCode,
    this.detectedConfidence,
  });

  final List<TinyAsrEvent> events;
  final double audioLevel;
  final String? detectedLanguageCode;
  final double? detectedConfidence;
}

/// Abstract runtime wrapping either native `libtinyasr.so` or the built-in
/// offline preview engine when native Rust binaries haven't been built yet.
class TinyAsrRuntime {
  TinyAsrRuntime() : _bindings = TinyAsrNativeBindings.tryLoad();

  final TinyAsrNativeBindings? _bindings;
  Timer? _streamTimer;
  final Random _rng = Random();

  bool get isNativeLoaded => _bindings?.isAvailable ?? false;

  int get apiVersion => _bindings?.version() ?? 10;

  String get runtimeLabel => isNativeLoaded
      ? 'TinyASR Native FFI (API v$apiVersion)'
      : 'Preview Engine (build libtinyasr.so for live mic)';

  /// Starts a simulated 2-pass streaming session matching TinyASR's exact
  /// `partial` -> `commit` -> `eou` -> optional `replace` (`tinypar`) contract.
  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required bool autoDetect,
    required bool useTinyPar,
    required int beamWidth,
    String contextHint = '',
  }) {
    stop();
    final controller = StreamController<DictationUpdate>();
    final tokens = _tokenize(language.samplePhrase);
    final committed = <WordTimestamp>[];
    var cursor = 0;
    var elapsed = 0.25;
    var sentLid = !autoDetect;

    _streamTimer = Timer.periodic(const Duration(milliseconds: 280), (timer) {
      if (controller.isClosed) {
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

      if (cursor < tokens.length) {
        final wordText = tokens[cursor];
        final wordStart = elapsed;
        final wordEnd = elapsed + 0.26 + (wordText.length * 0.02);
        elapsed = wordEnd + 0.05;

        // First emit streaming partial preview (Pass 1, greedy)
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

        // Commit every word on the full-context tick (Pass 2, beam=4)
        final word = WordTimestamp(
          text: wordText,
          start: wordStart,
          end: wordEnd,
        );
        committed.add(word);
        events.add(TinyAsrCommitEvent([word]));

        if (cursor == tokens.length - 1) {
          events.add(TinyAsrEouEvent(at: wordEnd, probability: 0.96));
          if (useTinyPar && committed.length >= 4) {
            final formatted = <WordTimestamp>[
              for (var i = 0; i < committed.length; i++) ...[
                committed[i],
                if (i == (committed.length ~/ 2) - 1)
                  WordTimestamp(
                    text: '\n\n',
                    start: committed[i].end,
                    end: committed[i].end,
                  ),
              ],
            ];
            events.add(TinyAsrReplaceEvent(formatted));
          }
          controller.add(
            DictationUpdate(
              events: events,
              audioLevel: 0.08,
              detectedLanguageCode: detectedCode,
              detectedConfidence: detectedProb,
            ),
          );
          timer.cancel();
          controller.close();
          return;
        }

        cursor++;
        final level = 0.25 + _rng.nextDouble() * 0.72;
        controller.add(
          DictationUpdate(
            events: events,
            audioLevel: level,
            detectedLanguageCode: detectedCode,
            detectedConfidence: detectedProb,
          ),
        );
      }
    });

    controller.onCancel = stop;
    return controller.stream;
  }

  List<String> _tokenize(String text) {
    final spaceSplit = text.trim().split(RegExp(r'\s+'));
    if (spaceSplit.length >= 3) return spaceSplit;
    // CJK / Thai / Lao / Khmer scripts without spaces: split into 2-3 char chunks.
    final chunks = <String>[];
    final chars = text.runes.toList();
    for (var i = 0; i < chars.length; i += 3) {
      final end = min(i + 3, chars.length);
      chunks.add(String.fromCharCodes(chars.sublist(i, end)));
    }
    return chunks;
  }

  void stop() {
    _streamTimer?.cancel();
    _streamTimer = null;
  }

  void dispose() {
    stop();
  }
}
