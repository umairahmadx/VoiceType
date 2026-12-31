import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/overlay_repository.dart';
import '../../data/repositories/pack_repository.dart';
import '../../data/services/overlay_platform_service.dart';
import '../../data/services/pack_download_service.dart';
import '../../data/services/tinyasr_runtime.dart';
import '../../domain/app_states.dart';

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

final overlayPlatformServiceProvider = Provider<OverlayPlatformService>((ref) {
  return MethodChannelOverlayPlatformService();
});

final overlayRepositoryProvider = Provider<OverlayRepository>((ref) {
  return OverlayRepository(
    platformService: ref.watch(overlayPlatformServiceProvider),
  );
});

final speechRuntimeProvider = Provider<SpeechRuntime>((ref) {
  final runtime = NativeTinyAsrRuntime(
    platformService: ref.watch(overlayPlatformServiceProvider),
  );
  ref.onDispose(runtime.dispose);
  return runtime;
});

class NativeEngineStatusViewModel extends Notifier<NativeEngineStatus> {
  @override
  NativeEngineStatus build() => const NativeEngineStatus();

  Future<void> refresh() async {
    final repo = ref.read(overlayRepositoryProvider);
    final status = await repo.getNativeStatus();
    if (!ref.mounted) return;
    state = status;
  }
}

final nativeEngineStatusProvider =
    NotifierProvider<NativeEngineStatusViewModel, NativeEngineStatus>(
  NativeEngineStatusViewModel.new,
);
