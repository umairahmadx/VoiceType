import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/tinyasr_catalog.dart';
import '../engine/tinyasr_engine.dart';
import '../models/language_pack.dart';
import '../platform/overlay_bridge.dart';

enum AppStage {
  onboarding,
  permissions,
  studio,
}

class AppController extends ChangeNotifier {
  AppController({TinyAsrRuntime? runtime})
      : runtime = runtime ?? TinyAsrRuntime();

  final TinyAsrRuntime runtime;

  AppStage stage = AppStage.onboarding;
  ThemeMode themeMode = ThemeMode.system;

  // Permissions state
  PermissionStatusState permissions = const PermissionStatusState();

  // Installed packs (default preload en-ru-uk ~31.9 MiB)
  final Set<String> installedPackIds = {'en-ru-uk'};
  final Map<String, double> downloadProgress = {};

  // Active recognition configuration
  String activeLanguageCode = 'en';
  bool autoDetectLanguage = false; // tinylid (~4 MiB) pre-step
  bool useTinyPar = true; // tinypar (~700 KB) paragraph splitter
  bool lowCpuMode = false;
  int beamWidth = 4; // 4 = accurate full-context pass, 1 = fast greedy
  int cpuThreads = 2;
  String contextBiasing = '';

  // Floating Extension Flow Button configuration
  bool floatingButtonEnabled = false;
  bool showInAppBubbleSimulator = false;
  double bubbleSizeDp = 58;
  double bubbleOpacity = 0.94;
  bool bubbleSnapToEdge = true;
  bool autoPasteFallback = true;

  // Live dictation state
  bool isListening = false;
  double audioLevel = 0;
  List<WordTimestamp> committedWords = [];
  List<WordTimestamp> partialWords = [];
  TinyAsrEouEvent? lastEouEvent;
  String? lastDetectedLanguage;
  double? lastDetectedConfidence;
  String lastInjectedPreview = '';
  int? lastSessionDurationMs;
  DateTime? _sessionStartedAt;
  StreamSubscription<DictationUpdate>? _sessionSub;
  final Map<String, Timer> _downloadTimers = {};

  SupportedLanguage get activeLanguage =>
      TinyAsrCatalog.languageByCode(activeLanguageCode);

  LanguagePack get activePack =>
      TinyAsrCatalog.packById(activeLanguage.packId);

  bool isPackInstalled(String packId) => installedPackIds.contains(packId);

  double get totalInstalledMiB {
    var total = TinyAsrCatalog.sileroVadSizeMiB;
    for (final id in installedPackIds) {
      total += TinyAsrCatalog.packById(id).sizeMiB;
    }
    if (autoDetectLanguage) total += TinyAsrCatalog.tinylidSizeMiB;
    if (useTinyPar) total += TinyAsrCatalog.tinyparSizeMiB;
    return total;
  }

  String get committedText {
    if (committedWords.isEmpty) return '';
    final buffer = StringBuffer();
    for (var i = 0; i < committedWords.length; i++) {
      final token = committedWords[i].text;
      if (token == '\n' || token == '\n\n') {
        buffer.write(token);
      } else {
        if (buffer.isNotEmpty &&
            !buffer.toString().endsWith('\n') &&
            !buffer.toString().endsWith(' ')) {
          buffer.write(' ');
        }
        buffer.write(token);
      }
    }
    return buffer.toString();
  }

  String get partialText => partialWords.map((w) => w.text).join(' ');

  void completeOnboarding() {
    stage = AppStage.permissions;
    notifyListeners();
  }

  void completePermissions() {
    stage = AppStage.studio;
    notifyListeners();
  }

  void reopenPermissions() {
    stage = AppStage.permissions;
    notifyListeners();
  }

  void reopenOnboarding() {
    stage = AppStage.onboarding;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  Future<void> refreshPermissions() async {
    if (!OverlayBridge.supportsSystemOverlay) return;
    permissions = await OverlayBridge.checkPermissions();
    notifyListeners();
  }

  Future<void> requestPermission(PermissionKey key) async {
    final granted = await OverlayBridge.requestPermission(key);
    permissions = switch (key) {
      PermissionKey.microphone => permissions.copyWith(microphone: granted),
      PermissionKey.overlay => permissions.copyWith(overlay: granted),
      PermissionKey.accessibility => permissions.copyWith(accessibility: granted),
      PermissionKey.notifications => permissions.copyWith(notifications: granted),
    };
    notifyListeners();
  }

  void grantAllDemoPermissions() {
    permissions = const PermissionStatusState(
      microphone: true,
      overlay: true,
      accessibility: true,
      notifications: true,
    );
    notifyListeners();
  }

  void selectLanguage(String code) {
    activeLanguageCode = code;
    final packId = TinyAsrCatalog.languageByCode(code).packId;
    if (!installedPackIds.contains(packId)) {
      startPackDownload(packId);
    }
    notifyListeners();
  }

  void startPackDownload(String packId) {
    if (installedPackIds.contains(packId) || downloadProgress.containsKey(packId)) {
      return;
    }
    downloadProgress[packId] = 0.05;
    notifyListeners();

    final timer = Timer.periodic(const Duration(milliseconds: 90), (t) {
      final current = (downloadProgress[packId] ?? 0) + 0.14;
      if (current >= 1.0) {
        downloadProgress.remove(packId);
        installedPackIds.add(packId);
        t.cancel();
        _downloadTimers.remove(packId);
      } else {
        downloadProgress[packId] = current;
      }
      notifyListeners();
    });
    _downloadTimers[packId] = timer;
  }

  void removePack(String packId) {
    if (packId == 'en-ru-uk') return; // keep default pack
    installedPackIds.remove(packId);
    if (activeLanguage.packId == packId) {
      activeLanguageCode = 'en';
    }
    notifyListeners();
  }

  void setAutoDetectLanguage(bool value) {
    autoDetectLanguage = value;
    notifyListeners();
  }

  void setUseTinyPar(bool value) {
    useTinyPar = value;
    notifyListeners();
  }

  void setLowCpuMode(bool value) {
    lowCpuMode = value;
    notifyListeners();
  }

  void setBeamWidth(int value) {
    beamWidth = value;
    notifyListeners();
  }

  void setCpuThreads(int value) {
    cpuThreads = value.clamp(1, 4);
    notifyListeners();
  }

  void setContextBiasing(String value) {
    contextBiasing = value;
    notifyListeners();
  }

  void setBubbleSize(double value) {
    bubbleSizeDp = value.clamp(46, 76);
    notifyListeners();
  }

  void setBubbleOpacity(double value) {
    bubbleOpacity = value.clamp(0.55, 1.0);
    notifyListeners();
  }

  void setBubbleSnapToEdge(bool value) {
    bubbleSnapToEdge = value;
    notifyListeners();
  }

  void setAutoPasteFallback(bool value) {
    autoPasteFallback = value;
    notifyListeners();
  }

  Future<void> setFloatingButtonEnabled(bool enabled) async {
    floatingButtonEnabled = enabled;
    if (enabled) {
      await OverlayBridge.startFloatingButton(
        sizeDp: bubbleSizeDp,
        opacity: bubbleOpacity,
        snapToEdge: bubbleSnapToEdge,
        languageCode: activeLanguageCode,
      );
      showInAppBubbleSimulator = true;
    } else {
      await OverlayBridge.stopFloatingButton();
      showInAppBubbleSimulator = false;
    }
    notifyListeners();
  }

  void setInAppBubbleSimulator(bool visible) {
    showInAppBubbleSimulator = visible;
    notifyListeners();
  }

  void toggleDictation({bool injectIntoPreview = false}) {
    if (isListening) {
      stopDictation();
    } else {
      startDictation(injectIntoPreview: injectIntoPreview);
    }
  }

  void startDictation({bool injectIntoPreview = false}) {
    stopDictation(clearState: false);
    committedWords = [];
    partialWords = [];
    lastEouEvent = null;
    lastDetectedLanguage = null;
    lastDetectedConfidence = null;
    lastSessionDurationMs = null;
    isListening = true;
    audioLevel = 0.25;
    _sessionStartedAt = DateTime.now();
    notifyListeners();

    _sessionSub = runtime
        .startSession(
      language: activeLanguage,
      autoDetect: autoDetectLanguage,
      useTinyPar: useTinyPar,
      beamWidth: beamWidth,
      contextHint: contextBiasing,
    )
        .listen(
      (update) {
        audioLevel = update.audioLevel;
        if (update.detectedLanguageCode != null) {
          lastDetectedLanguage = update.detectedLanguageCode;
          lastDetectedConfidence = update.detectedConfidence;
        }
        for (final event in update.events) {
          switch (event) {
            case TinyAsrPartialEvent(:final open, :final tail):
              partialWords = [...open, ...tail];
            case TinyAsrCommitEvent(:final words):
              committedWords = [...committedWords, ...words];
            case TinyAsrReplaceEvent(:final words):
              committedWords = words;
            case TinyAsrEouEvent():
              lastEouEvent = event;
          }
        }
        if (injectIntoPreview) {
          lastInjectedPreview = committedText;
          OverlayBridge.injectText(
            committedText,
            autoPasteFallback: autoPasteFallback,
          );
        }
        notifyListeners();
      },
      onDone: () {
        isListening = false;
        audioLevel = 0;
        partialWords = [];
        if (_sessionStartedAt != null) {
          lastSessionDurationMs =
              DateTime.now().difference(_sessionStartedAt!).inMilliseconds;
        }
        notifyListeners();
      },
    );
  }

  void stopDictation({bool clearState = true}) {
    _sessionSub?.cancel();
    _sessionSub = null;
    runtime.stop();
    if (clearState) {
      isListening = false;
      audioLevel = 0;
      partialWords = [];
      notifyListeners();
    }
  }

  void clearTranscript() {
    stopDictation();
    committedWords = [];
    partialWords = [];
    lastEouEvent = null;
    lastDetectedLanguage = null;
    lastDetectedConfidence = null;
    lastSessionDurationMs = null;
    notifyListeners();
  }

  void clearInjectedPreview() {
    lastInjectedPreview = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    for (final timer in _downloadTimers.values) {
      timer.cancel();
    }
    runtime.dispose();
    super.dispose();
  }
}
