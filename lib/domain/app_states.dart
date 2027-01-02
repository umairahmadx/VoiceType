import 'language_pack.dart';

enum AppStage {
  onboarding,
  permissions,
  studio,
}

enum AppThemePreference {
  system,
  light,
  dark,
}

enum PermissionKey {
  microphone,
  overlay,
  ime,
  notifications,
}

class PermissionStatusState {
  const PermissionStatusState({
    this.microphone = false,
    this.overlay = false,
    this.ime = false,
    this.notifications = false,
  });

  final bool microphone;
  final bool overlay;
  final bool ime;
  final bool notifications;

  bool isGranted(PermissionKey key) {
    return switch (key) {
      PermissionKey.microphone => microphone,
      PermissionKey.overlay => overlay,
      PermissionKey.ime => ime,
      PermissionKey.notifications => notifications,
    };
  }

  int get grantedCount =>
      (microphone ? 1 : 0) +
      (overlay ? 1 : 0) +
      (ime ? 1 : 0) +
      (notifications ? 1 : 0);

  bool get allCoreGranted => microphone && overlay && ime;

  PermissionStatusState copyWith({
    bool? microphone,
    bool? overlay,
    bool? ime,
    bool? notifications,
  }) {
    return PermissionStatusState(
      microphone: microphone ?? this.microphone,
      overlay: overlay ?? this.overlay,
      ime: ime ?? this.ime,
      notifications: notifications ?? this.notifications,
    );
  }
}

/// Single source of truth for floating Extension Flow Button state.
enum OverlayMode {
  off,
  systemOverlay,
  simulator,
}

class OverlayConfig {
  const OverlayConfig({
    this.sizeDp = 58,
    this.opacity = 0.94,
    this.snapToEdge = true,
    this.autoPasteFallback = true,
  });

  final double sizeDp;
  final double opacity;
  final bool snapToEdge;
  final bool autoPasteFallback;

  OverlayConfig copyWith({
    double? sizeDp,
    double? opacity,
    bool? snapToEdge,
    bool? autoPasteFallback,
  }) {
    return OverlayConfig(
      sizeDp: (sizeDp ?? this.sizeDp).clamp(46, 76),
      opacity: (opacity ?? this.opacity).clamp(0.55, 1.0),
      snapToEdge: snapToEdge ?? this.snapToEdge,
      autoPasteFallback: autoPasteFallback ?? this.autoPasteFallback,
    );
  }
}

class OverlayStateModel {
  const OverlayStateModel({
    this.mode = OverlayMode.off,
    this.isTransitioning = false,
    this.errorMessage,
  });

  final OverlayMode mode;
  final bool isTransitioning;
  final String? errorMessage;

  bool get isActive => mode != OverlayMode.off;

  OverlayStateModel copyWith({
    OverlayMode? mode,
    bool? isTransitioning,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OverlayStateModel(
      mode: mode ?? this.mode,
      isTransitioning: isTransitioning ?? this.isTransitioning,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class EngineSettings {
  const EngineSettings({
    this.autoDetectLanguage = false,
    this.useTinyPar = true,
    this.lowCpuMode = false,
    this.beamWidth = 4,
    this.cpuThreads = 2,
    this.contextBiasing = '',
    this.hinglishTransliterate = false,
  });

  final bool autoDetectLanguage;
  final bool useTinyPar;
  final bool lowCpuMode;
  final int beamWidth;
  final int cpuThreads;
  final String contextBiasing;
  final bool hinglishTransliterate;

  EngineSettings copyWith({
    bool? autoDetectLanguage,
    bool? useTinyPar,
    bool? lowCpuMode,
    int? beamWidth,
    int? cpuThreads,
    String? contextBiasing,
    bool? hinglishTransliterate,
  }) {
    return EngineSettings(
      autoDetectLanguage: autoDetectLanguage ?? this.autoDetectLanguage,
      useTinyPar: useTinyPar ?? this.useTinyPar,
      lowCpuMode: lowCpuMode ?? this.lowCpuMode,
      beamWidth: (beamWidth ?? this.beamWidth) == 1 ? 1 : 4,
      cpuThreads: (cpuThreads ?? this.cpuThreads).clamp(1, 4),
      contextBiasing: contextBiasing ?? this.contextBiasing,
      hinglishTransliterate:
          hinglishTransliterate ?? this.hinglishTransliterate,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.hapticsEnabled = true,
    this.engine = const EngineSettings(),
    this.overlay = const OverlayConfig(),
  });

  final AppThemePreference themePreference;
  final bool hapticsEnabled;
  final EngineSettings engine;
  final OverlayConfig overlay;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    bool? hapticsEnabled,
    EngineSettings? engine,
    OverlayConfig? overlay,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      engine: engine ?? this.engine,
      overlay: overlay ?? this.overlay,
    );
  }
}

class PacksState {
  const PacksState({
    required this.installedPackIds,
    this.downloadProgress = const {},
    this.downloadErrors = const {},
    this.activeLanguageCode = 'en',
    this.hasTinyPar = false,
    this.diskSynced = false,
  });

  final Set<String> installedPackIds;
  final Map<String, double> downloadProgress;
  final Map<String, String> downloadErrors;
  final String activeLanguageCode;
  final bool hasTinyPar;
  final bool diskSynced;

  bool isInstalled(String packId) => installedPackIds.contains(packId);
  bool isDownloading(String packId) => downloadProgress.containsKey(packId);

  PacksState copyWith({
    Set<String>? installedPackIds,
    Map<String, double>? downloadProgress,
    Map<String, String>? downloadErrors,
    String? activeLanguageCode,
    bool? hasTinyPar,
    bool? diskSynced,
  }) {
    return PacksState(
      installedPackIds: installedPackIds ?? this.installedPackIds,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadErrors: downloadErrors ?? this.downloadErrors,
      activeLanguageCode: activeLanguageCode ?? this.activeLanguageCode,
      hasTinyPar: hasTinyPar ?? this.hasTinyPar,
      diskSynced: diskSynced ?? this.diskSynced,
    );
  }
}

class DictationState {
  const DictationState({
    this.isListening = false,
    this.audioLevel = 0.0,
    this.committedWords = const [],
    this.partialWords = const [],
    this.transcriptLanguageCode,
    this.committedText = '',
    this.partialText = '',
    this.lastEouEvent,
    this.detectedLanguageCode,
    this.detectedConfidence,
    this.lastSessionDurationMs,
    this.injectedPreviewText = '',
    this.errorMessage,
  });

  final bool isListening;
  final double audioLevel;
  final List<WordTimestamp> committedWords;
  final List<WordTimestamp> partialWords;
  // The next language selection must not change the previous recording.
  final String? transcriptLanguageCode;
  final String committedText;
  final String partialText;
  final TinyAsrEouEvent? lastEouEvent;
  final String? detectedLanguageCode;
  final double? detectedConfidence;
  final int? lastSessionDurationMs;
  final String injectedPreviewText;
  final String? errorMessage;

  DictationState copyWith({
    bool? isListening,
    double? audioLevel,
    List<WordTimestamp>? committedWords,
    List<WordTimestamp>? partialWords,
    String? transcriptLanguageCode,
    String? committedText,
    String? partialText,
    TinyAsrEouEvent? lastEouEvent,
    bool clearEou = false,
    String? detectedLanguageCode,
    double? detectedConfidence,
    bool clearDetection = false,
    int? lastSessionDurationMs,
    bool clearDuration = false,
    String? injectedPreviewText,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DictationState(
      isListening: isListening ?? this.isListening,
      audioLevel: audioLevel ?? this.audioLevel,
      committedWords: committedWords ?? this.committedWords,
      partialWords: partialWords ?? this.partialWords,
      transcriptLanguageCode: transcriptLanguageCode ?? this.transcriptLanguageCode,
      committedText: committedText ?? this.committedText,
      partialText: partialText ?? this.partialText,
      lastEouEvent: clearEou ? null : (lastEouEvent ?? this.lastEouEvent),
      detectedLanguageCode: clearDetection
          ? null
          : (detectedLanguageCode ?? this.detectedLanguageCode),
      detectedConfidence: clearDetection
          ? null
          : (detectedConfidence ?? this.detectedConfidence),
      lastSessionDurationMs: clearDuration
          ? null
          : (lastSessionDurationMs ?? this.lastSessionDurationMs),
      injectedPreviewText: injectedPreviewText ?? this.injectedPreviewText,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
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

class NativeEngineStatus {
  const NativeEngineStatus({
    this.loaded = false,
    this.version = 0,
    this.error,
  });

  final bool loaded;
  final int version;
  final String? error;
}

class OverlayPlatformEvent {
  const OverlayPlatformEvent({
    required this.type,
    this.languageCode,
    this.message,
    this.json,
    this.audioLevel = 0.0,
  });

  /// Event types emitted by Android `TinyAsrEngineManager` & `FloatingMicService`:
  /// `'recording_started'` | `'recording_stopped'` | `'asr_events'` | `'hidden'` | `'error'`
  final String type;
  final String? languageCode;
  final String? message;
  final String? json;
  final double audioLevel;
}

