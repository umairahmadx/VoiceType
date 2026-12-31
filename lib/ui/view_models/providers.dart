import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/overlay_repository.dart';
import '../../data/repositories/pack_repository.dart';
import '../../data/services/overlay_platform_service.dart';
import '../../data/services/pack_download_service.dart';
import '../../data/services/tinyasr_runtime.dart';

final packDownloadServiceProvider = Provider<PackDownloadService>((ref) {
  final service = DioPackDownloadService();
  ref.onDispose(service.dispose);
  return service;
});

final packRepositoryProvider = Provider<PackRepository>((ref) {
  final repo = PackRepository(
    downloadService: ref.watch(packDownloadServiceProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final speechRuntimeProvider = Provider<SpeechRuntime>((ref) {
  final runtime = TinyAsrPreviewRuntime();
  ref.onDispose(runtime.dispose);
  return runtime;
});

final overlayPlatformServiceProvider = Provider<OverlayPlatformService>((ref) {
  return MethodChannelOverlayPlatformService();
});

final overlayRepositoryProvider = Provider<OverlayRepository>((ref) {
  return OverlayRepository(
    platformService: ref.watch(overlayPlatformServiceProvider),
  );
});
