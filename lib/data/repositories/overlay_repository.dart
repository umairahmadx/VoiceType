import '../../domain/app_states.dart';
import '../services/overlay_platform_service.dart';

class OverlayRepository {
  OverlayRepository({required this._platformService});

  final OverlayPlatformService _platformService;

  bool get supportsSystemOverlay => _platformService.supportsSystemOverlay;

  Future<PermissionStatusState> checkPermissions() =>
      _platformService.checkPermissions();

  Future<bool> requestPermission(PermissionKey key) =>
      _platformService.requestPermission(key);

  Future<bool> startOverlay({
    required OverlayConfig config,
    required String languageCode,
  }) =>
      _platformService.startOverlay(config: config, languageCode: languageCode);

  Future<void> updateOverlayConfig({
    required OverlayConfig config,
    required String languageCode,
  }) =>
      _platformService.updateOverlayConfig(
        config: config,
        languageCode: languageCode,
      );

  Future<void> syncRecordingState({required bool isRecording}) =>
      _platformService.syncRecordingState(isRecording: isRecording);

  Future<void> stopOverlay() => _platformService.stopOverlay();

  Future<bool> injectTextDelta({
    required String delta,
    required bool autoPasteFallback,
    required bool usesSpaces,
  }) =>
      _platformService.injectTextDelta(
        delta: delta,
        autoPasteFallback: autoPasteFallback,
        usesSpaces: usesSpaces,
      );

  Stream<OverlayPlatformEvent> overlayEvents() =>
      _platformService.overlayEvents();
}
