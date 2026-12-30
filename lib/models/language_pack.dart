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
    this.benchmark = const BenchmarkScore(),
  });

  final String code;
  final String name;
  final String nativeName;
  final String packId;
  final LanguageRegion region;
  final String samplePhrase;
  final bool isRtl;
  final BenchmarkScore benchmark;
}

class LanguagePack {
  const LanguagePack({
    required this.id,
    required this.fileName,
    required this.sizeMiB,
    required this.languages,
    this.isPreloaded = false,
  });

  final String id;
  final String fileName;
  final double sizeMiB;
  final List<SupportedLanguage> languages;
  final bool isPreloaded;

  String get huggingFaceUrl =>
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

  factory WordTimestamp.fromJson(Map<String, dynamic> json) {
    return WordTimestamp(
      text: json['text'] as String? ?? '',
      start: (json['start'] as num?)?.toDouble() ?? 0.0,
      end: (json['end'] as num?)?.toDouble() ?? 0.0,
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

enum PermissionKey {
  microphone,
  overlay,
  accessibility,
  notifications,
}

class PermissionStatusState {
  const PermissionStatusState({
    this.microphone = false,
    this.overlay = false,
    this.accessibility = false,
    this.notifications = false,
  });

  final bool microphone;
  final bool overlay;
  final bool accessibility;
  final bool notifications;

  bool isGranted(PermissionKey key) {
    return switch (key) {
      PermissionKey.microphone => microphone,
      PermissionKey.overlay => overlay,
      PermissionKey.accessibility => accessibility,
      PermissionKey.notifications => notifications,
    };
  }

  int get grantedCount =>
      (microphone ? 1 : 0) +
      (overlay ? 1 : 0) +
      (accessibility ? 1 : 0) +
      (notifications ? 1 : 0);

  bool get allCoreGranted => microphone && overlay && accessibility;

  PermissionStatusState copyWith({
    bool? microphone,
    bool? overlay,
    bool? accessibility,
    bool? notifications,
  }) {
    return PermissionStatusState(
      microphone: microphone ?? this.microphone,
      overlay: overlay ?? this.overlay,
      accessibility: accessibility ?? this.accessibility,
      notifications: notifications ?? this.notifications,
    );
  }
}
