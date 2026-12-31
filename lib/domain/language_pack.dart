enum LanguageRegion {
  all('All'),
  european('European'),
  southAsian('South Asian'),
  eastSeAsian('East & SE Asian'),
  middleEastAfrica('Middle East & Africa'),
  slavicCentralAsia('Slavic & Central Asia');

  const LanguageRegion(this.label);
  final String label;
}

class BenchmarkScore {
  const BenchmarkScore({
    this.fleursWer,
    this.fleursCer,
    this.cv17Wer,
    this.cv17Cer,
    this.mlKitFleursWer,
    this.appleSpeechFleursWer,
    this.appleDictFleursWer,
  });

  final double? fleursWer;
  final double? fleursCer;
  final double? cv17Wer;
  final double? cv17Cer;
  final double? mlKitFleursWer;
  final double? appleSpeechFleursWer;
  final double? appleDictFleursWer;
}

class SupportedLanguage {
  const SupportedLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.packId,
    required this.region,
    required this.samplePhrase,
    this.isRtl = false,
    this.usesSpaces = true,
    this.engineCode,
    this.benchmark = const BenchmarkScore(),
  });

  final String code;
  final String name;
  final String nativeName;
  final String packId;
  final LanguageRegion region;
  final String samplePhrase;
  final bool isRtl;
  final bool usesSpaces;

  /// Optional TinyASR C API slot override (e.g. Vani's unified Latin model
  /// expects `'en'` for Hinglish/Tenglish code-switching).
  final String? engineCode;
  final BenchmarkScore benchmark;

  String get effectiveEngineCode => engineCode ?? code;
}

class LanguagePack {
  const LanguagePack({
    required this.id,
    required this.fileName,
    required this.sizeMiB,
    required this.languages,
    this.isPreloaded = false,
    this.customUrl,
  });

  final String id;
  final String fileName;
  final double sizeMiB;
  final List<SupportedLanguage> languages;
  final bool isPreloaded;
  final String? customUrl;

  String get huggingFaceUrl =>
      customUrl ??
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/$fileName';
}

class WordTimestamp {
  const WordTimestamp({
    required this.text,
    required this.start,
    required this.end,
  });

  final String text;
  final double start;
  final double end;

  static WordTimestamp? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final text = raw['text'];
    final start = raw['start'];
    final end = raw['end'];
    if (text is! String) return null;
    final parsedStart = start is num ? start.toDouble() : 0.0;
    final parsedEnd = end is num ? end.toDouble() : parsedStart;
    return WordTimestamp(
      text: text,
      start: parsedStart,
      end: parsedEnd < parsedStart ? parsedStart : parsedEnd,
    );
  }
}

sealed class TinyAsrEvent {
  const TinyAsrEvent();
}

class TinyAsrCommitEvent extends TinyAsrEvent {
  const TinyAsrCommitEvent(this.words);
  final List<WordTimestamp> words;
}

class TinyAsrReplaceEvent extends TinyAsrEvent {
  const TinyAsrReplaceEvent(this.words);
  final List<WordTimestamp> words;
}

class TinyAsrPartialEvent extends TinyAsrEvent {
  const TinyAsrPartialEvent({required this.open, required this.tail});
  final List<WordTimestamp> open;
  final List<WordTimestamp> tail;
}

class TinyAsrEouEvent extends TinyAsrEvent {
  const TinyAsrEouEvent({required this.at, required this.probability});
  final double at;
  final double probability;

  bool get sentenceEnded => probability > 0.5;
}
