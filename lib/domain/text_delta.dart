import 'language_pack.dart';

/// Pure utility for script-aware joining and incremental text delta tracking.
///
/// Prevents quadratic text duplication when forwarding streaming commits to
/// Android's `AccessibilityService`, and avoids inserting bogus ASCII spaces
/// into non-spaced scripts (CJK, Thai, Lao, Khmer, Burmese) or before punctuation.
class ScriptTextFormatter {
  ScriptTextFormatter._();

  static const Set<String> _unspacedCodes = {
    'zh',
    'zh-hans',
    'zh-hant',
    'yue',
    'ja',
    'ja-hira',
    'ja-kana',
    'th',
    'lo',
    'km',
    'my',
  };

  static final RegExp _leadingPunctuation =
      RegExp(r'^[.,!?;:)\]}。？！、，；：।॥،؛؟۔…]');

  static bool languageUsesSpaces(String languageCode) {
    return !_unspacedCodes.contains(languageCode.toLowerCase());
  }

  /// Appends [delta] onto [existing] with script-aware spacing and no duplicate
  /// spaces (used both for cross-session Test Lab preview and parity with Android).
  static String appendDelta(
    String existing,
    String delta, {
    required bool usesSpaces,
  }) {
    if (delta.isEmpty) return existing;
    if (existing.isEmpty) {
      return usesSpaces ? delta.trimLeft() : delta;
    }
    final prevEndsWs = existing.endsWith(' ') || existing.endsWith('\n');
    final normalizedDelta =
        (usesSpaces && prevEndsWs) ? delta.trimLeft() : delta;
    if (normalizedDelta.isEmpty) return existing;
    final needsSpace = usesSpaces &&
        !prevEndsWs &&
        !normalizedDelta.startsWith(' ') &&
        !normalizedDelta.startsWith('\n') &&
        !_leadingPunctuation.hasMatch(normalizedDelta);
    return needsSpace ? '$existing $normalizedDelta' : '$existing$normalizedDelta';
  }

  static String joinTokens(
    List<WordTimestamp> words, {
    required bool usesSpaces,
  }) {
    if (words.isEmpty) return '';
    final buffer = StringBuffer();
    for (final word in words) {
      final token = word.text;
      if (token.isEmpty) continue;
      if (token == '\n' || token == '\n\n') {
        buffer.write(token);
        continue;
      }
      if (buffer.isNotEmpty) {
        final current = buffer.toString();
        final endsWithBreak = current.endsWith('\n') || current.endsWith(' ');
        final isPunct = _leadingPunctuation.hasMatch(token);
        if (usesSpaces && !endsWithBreak && !isPunct) {
          buffer.write(' ');
        }
      }
      buffer.write(token);
    }
    return buffer.toString();
  }

  static String joinPartial(
    List<WordTimestamp> partial, {
    required String existingCommitted,
    required bool usesSpaces,
  }) {
    final text = joinTokens(partial, usesSpaces: usesSpaces);
    if (text.isEmpty) return '';
    if (existingCommitted.isEmpty ||
        !usesSpaces ||
        existingCommitted.endsWith('\n') ||
        existingCommitted.endsWith(' ') ||
        _leadingPunctuation.hasMatch(text)) {
      return text;
    }
    return ' $text';
  }
}

/// Computes exact incremental text deltas so each committed word is injected
/// into external apps at most once.
class TextDeltaTracker {
  String _lastCommitted = '';

  String get lastCommitted => _lastCommitted;

  void reset() {
    _lastCommitted = '';
  }

  /// Returns only the newly appended substring relative to the previous snapshot.
  ///
  /// Returns `''` when the snapshot is unchanged or empty (prevents empty/no-op
  /// IPC calls to Android AccessibilityService).
  /// When a `replace` event rewrites earlier text (e.g. `tinypar` inserting
  /// `\n\n`), returns `null` to signal a non-append rewrite that shouldn't be
  /// blindly re-inserted.
  String? nextAppendDelta(String fullCommitted) {
    if (fullCommitted.isEmpty || fullCommitted == _lastCommitted) {
      return '';
    }
    if (fullCommitted.startsWith(_lastCommitted)) {
      final delta = fullCommitted.substring(_lastCommitted.length);
      _lastCommitted = fullCommitted;
      return delta;
    }
    // Non-prefix rewrite (e.g., paragraph formatting replace pass).
    _lastCommitted = fullCommitted;
    return null;
  }
}
