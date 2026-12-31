import 'dart:async';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_event_parser.dart';
import 'overlay_platform_service.dart';

abstract interface class SpeechRuntime {
  bool get isNativeLinked;
  int get apiVersion;
  String get runtimeLabel;

  Future<NativeEngineStatus> refreshNativeStatus();

  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required EngineSettings settings,
    required bool commitToTarget,
  });

  void stop();
  void dispose();
}

/// Real native Android TinyASR speech runtime backed by `TinyAsrEngineManager`
/// (16 kHz mono `AudioRecord` + `libtinyasr_jni.so`).
///
/// ZERO simulation and ZERO hardcoded sample-phrase replay. On platforms without
/// the native Android library (e.g. Web), returns an explicit error explaining
/// that live offline recognition requires the Android APK.
class NativeTinyAsrRuntime implements SpeechRuntime {
  NativeTinyAsrRuntime({required this._platformService});

  final OverlayPlatformService _platformService;
  NativeEngineStatus _status = const NativeEngineStatus();
  StreamSubscription<OverlayPlatformEvent>? _eventSub;
  StreamController<DictationUpdate>? _activeController;
  int _sessionGen = 0;
  bool _disposed = false;

  @override
  bool get isNativeLinked => _status.loaded;

  @override
  int get apiVersion => _status.version;

  @override
  String get runtimeLabel {
    if (!_platformService.supportsSystemOverlay) {
      return 'Android APK required for live mic';
    }
    if (_status.loaded) {
      return 'TinyASR Native v${_status.version} (Offline)';
    }
    return _status.error ?? 'Checking native TinyASR...';
  }

  @override
  Future<NativeEngineStatus> refreshNativeStatus() async {
    final latest = await _platformService.getNativeStatus();
    _status = latest;
    return latest;
  }

  @override
  Stream<DictationUpdate> startSession({
    required SupportedLanguage language,
    required EngineSettings settings,
    required bool commitToTarget,
  }) {
    if (_disposed) {
      return const Stream.empty();
    }
    stop();

    if (!_platformService.supportsSystemOverlay) {
      return Stream<DictationUpdate>.error(
        StateError(
          'Live offline TinyASR speech recognition runs on Android (arm64-v8a).',
        ),
      );
    }

    final gen = ++_sessionGen;
    _activeController = StreamController<DictationUpdate>();
    _activeController!.onCancel = () {
      if (gen == _sessionGen) {
        stop();
      }
    };

    _eventSub = _platformService.overlayEvents().listen(
      (event) {
        if (_disposed ||
            gen != _sessionGen ||
            _activeController == null ||
            _activeController!.isClosed) {
          return;
        }
        switch (event.type) {
          case 'asr_events':
            final parsed = TinyAsrEventParser.parseJsonArray(event.json);
            _activeController!.add(
              DictationUpdate(
                events: parsed,
                audioLevel: event.audioLevel.clamp(0.0, 1.0),
              ),
            );
          case 'recording_stopped':
            _closeCurrentController(gen);
          case 'error':
            _activeController!.addError(
              StateError(event.message ?? 'TinyASR engine error.'),
            );
            _closeCurrentController(gen);
        }
      },
      onError: (Object error) {
        if (_disposed ||
            gen != _sessionGen ||
            _activeController == null ||
            _activeController!.isClosed) {
          return;
        }
        _activeController!.addError(error);
        _closeCurrentController(gen);
      },
    );

    unawaited(
      _platformService
          .startDictation(
            packId: language.packId,
            languageCode: language.code,
            settings: settings,
            commitToTarget: commitToTarget,
          )
          .then((started) {
        if (_disposed ||
            gen != _sessionGen ||
            _activeController == null ||
            _activeController!.isClosed) {
          return;
        }
        if (!started) {
          // Wait briefly in case native error event arrived first, then close.
          _closeCurrentController(gen);
        }
      }),
    );

    return _activeController!.stream;
  }

  void _closeCurrentController(int gen) {
    if (gen != _sessionGen) return;
    unawaited(_eventSub?.cancel());
    _eventSub = null;
    if (_activeController != null && !_activeController!.isClosed) {
      unawaited(_activeController!.close());
    }
    _activeController = null;
  }

  @override
  void stop() {
    _sessionGen++;
    unawaited(_eventSub?.cancel());
    _eventSub = null;
    if (_activeController != null && !_activeController!.isClosed) {
      unawaited(_activeController!.close());
    }
    _activeController = null;
    if (_platformService.supportsSystemOverlay) {
      unawaited(_platformService.stopDictation());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_eventSub?.cancel());
    _eventSub = null;
    unawaited(_activeController?.close());
    _activeController = null;
    _sessionGen++;
  }
}
