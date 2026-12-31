import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_states.dart';
import 'providers.dart';

class PermissionsViewModel extends Notifier<PermissionStatusState> {
  int _reqSeq = 0;

  @override
  PermissionStatusState build() => const PermissionStatusState();

  Future<void> refresh() async {
    final seq = ++_reqSeq;
    final repo = ref.read(overlayRepositoryProvider);
    if (!repo.supportsSystemOverlay) return;
    final latest = await repo.checkPermissions();
    if (!ref.mounted || seq != _reqSeq) return;
    state = latest;
  }

  Future<bool> request(PermissionKey key) async {
    final seq = ++_reqSeq;
    final repo = ref.read(overlayRepositoryProvider);
    final granted = await repo.requestPermission(key);
    if (!ref.mounted || seq != _reqSeq) return granted;
    state = switch (key) {
      PermissionKey.microphone => state.copyWith(microphone: granted),
      PermissionKey.overlay => state.copyWith(overlay: granted),
      PermissionKey.ime => state.copyWith(ime: granted),
      PermissionKey.notifications => state.copyWith(notifications: granted),
    };
    return granted;
  }

  Future<bool> openImePicker() {
    return ref.read(overlayRepositoryProvider).openImePicker();
  }

  void grantAllDemo() {
    state = const PermissionStatusState(
      microphone: true,
      overlay: true,
      ime: true,
      notifications: true,
    );
  }
}

final permissionsVmProvider =
    NotifierProvider<PermissionsViewModel, PermissionStatusState>(
  PermissionsViewModel.new,
);
