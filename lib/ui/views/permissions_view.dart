import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import '../widgets/studio_layout.dart';

/// Each permission is optional until the user starts its associated feature.
class PermissionsView extends ConsumerWidget {
  const PermissionsView({super.key});

  static const _items = [
    (
      PermissionKey.microphone,
      Icons.mic_none_rounded,
      'Mic',
      'Turn speech into text',
    ),
    (
      PermissionKey.overlay,
      Icons.picture_in_picture_alt_rounded,
      'Floating mic',
      'Show the mic over other apps',
    ),
    (
      PermissionKey.ime,
      Icons.keyboard_outlined,
      'Keyboard',
      'Dictate into a text field',
    ),
    (
      PermissionKey.notifications,
      Icons.notifications_none_rounded,
      'Notifications',
      'Show floating mic status',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.studio;
    final perms = ref.watch(permissionsVmProvider);
    final model = ref.read(permissionsVmProvider.notifier);
    final android = ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final haptics = ref.watch(
      settingsVmProvider.select((v) => v.hapticsEnabled),
    );

    void close() {
      StudioHaptics.tick(enabled: haptics);
      ref.read(appStageVmProvider.notifier).completePermissions();
    }

    Future<void> request(PermissionKey key) async {
      StudioHaptics.tick(enabled: haptics);
      final granted = await model.request(key);
      if (granted && context.mounted) StudioHaptics.success(enabled: haptics);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: Scaffold(
        body: SafeArea(
          child: StudioPage(
            width: 520,
            child: Column(
              children: [
                PageTitle(
                  'Permissions',
                  trailing: IconButton(
                    tooltip: 'Close',
                    onPressed: close,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: [
                      SectionHeading('${perms.grantedCount} of 4 enabled'),
                      RowGroup([
                        for (final (key, icon, label, purpose) in _items)
                          OptionRow(
                            icon,
                            label,
                            subtitle: purpose,
                            accessory: perms.isGranted(key)
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    semanticLabel: 'Enabled',
                                    color: s.sage,
                                  )
                                : Text(
                                    'Allow',
                                    style: TextStyle(
                                      color: s.vermilion,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                            onTap: perms.isGranted(key)
                                ? null
                                : () => request(key),
                          ),
                      ]),
                      const SizedBox(height: 16),
                      Text(
                        android
                            ? 'Enable only the features you use. You can revoke access in Android settings.'
                            : 'Preview permissions here. No device settings will change.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 18),
                      if (android && perms.ime)
                        OutlinedButton.icon(
                          onPressed: model.openImePicker,
                          icon: const Icon(Icons.keyboard_outlined),
                          label: const Text('Switch keyboard'),
                        )
                      else if (!android && perms.grantedCount < 4)
                        OutlinedButton(
                          onPressed: () {
                            StudioHaptics.success(enabled: haptics);
                            model.grantAllDemo();
                          },
                          child: const Text('Preview all enabled'),
                        ),
                      const SizedBox(height: 10),
                      FilledButton(onPressed: close, child: const Text('Done')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
