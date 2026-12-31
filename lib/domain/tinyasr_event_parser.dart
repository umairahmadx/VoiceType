import 'dart:convert';

import 'language_pack.dart';

/// Parses the JSON event array emitted by `tinyasr_session_push` and
/// `tinyasr_session_finish` per `include/tinyasr.h` (API version 10).
///
/// Never throws on malformed JSON or unexpected payload shapes.
class TinyAsrEventParser {
  TinyAsrEventParser._();

  static List<TinyAsrEvent> parseJsonArray(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const [];
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      return const [];
    }
    if (decoded is! List) return const [];

    final events = <TinyAsrEvent>[];
    for (final entry in decoded) {
      if (entry is! Map) continue;
      final type = entry['type'];
      if (type is! String) continue;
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
          final at = entry['at'];
          final p = entry['p'];
          events.add(
            TinyAsrEouEvent(
              at: at is num ? at.toDouble() : 0.0,
              probability: p is num ? p.toDouble() : 0.0,
            ),
          );
      }
    }
    return events;
  }

  static List<WordTimestamp> _parseWords(Object? raw) {
    if (raw is! List) return const [];
    final words = <WordTimestamp>[];
    for (final item in raw) {
      final word = WordTimestamp.tryFromJson(item);
      if (word != null) words.add(word);
    }
    return words;
  }
}
