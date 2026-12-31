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

  Future<NativeEngineStatus> getNativeStatus() =>
      _platformService.getNativeStatus();

  Future<String?> getModelsDirectory() =>
      _platformService.getModelsDirectory();

  Future<List<String>> listInstalledPacks() =>
      _platformService.listInstalledPacks();

  Future<bool> deletePackFiles(String packId) =>
      _platformService.deletePackFiles(packId);

  Future<void> saveEnginePrefs({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
  }) =>
      _platformService.saveEnginePrefs(
        packId: packId,
        languageCode: languageCode,
        settings: settings,
      );

  Future<bool> startDictation({
    required String packId,
    required String languageCode,
    required EngineSettings settings,
    required bool commitToTarget,
  }) =>
      _platformService.startDictation(
        packId: packId,
        languageCode: languageCode,
        settings: settings,
        commitToTarget: commitToTarget,
      );

  Future<void> stopDictation() => _platformService.stopDictation();

  Future<bool> openImePicker() => _platformService.openImePicker();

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

  Future<void> stopOverlay() => _platformService.stopOverlay();

  Stream<OverlayPlatformEvent> overlayEvents() =>
      _platformService.overlayEvents();
}
