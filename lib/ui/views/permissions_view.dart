import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import '../widgets/studio_components.dart';

/// Compact 2x2 visual permissions dashboard (accessed on demand via shield
/// button or Settings — never blocks onboarding).
class PermissionsView extends ConsumerWidget {
  const PermissionsView({super.key});

  static const _items = [
    (PermissionKey.microphone, Icons.mic_rounded, 'Mic'),
    (PermissionKey.overlay, Icons.layers_rounded, 'Overlay'),
    (PermissionKey.ime, Icons.keyboard_rounded, 'Keyboard'),
    (PermissionKey.notifications, Icons.notifications_rounded, 'Alerts'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.studio;
    final perms = ref.watch(permissionsVmProvider);
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final haptics = ref.watch(settingsVmProvider.select((v) => v.hapticsEnabled));

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                StudioHeaderBar(
                  indexLabel: 'OS',
                  title: 'Permissions',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${perms.grantedCount}/4',
                        style: StudioTheme.monoStyle.copyWith(
                          color: perms.allCoreGranted ? s.sage : s.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(appStageVmProvider.notifier)
                              .completePermissions();
                        },
                        icon: const Icon(Icons.close_rounded, size: 19),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    children: [
                      Card(
                        child: AspectRatio(
                          aspectRatio: 16 / 6.5,
                          child: Image.asset(
                            'assets/images/hero_permissions_switch.jpg',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      StudioGroupLabel(
                        text: 'System Switches',
                        trailing: !supportsOverlay
                            ? TextButton(
                                onPressed: () {
                                  StudioHaptics.success(enabled: haptics);
                                  ref
                                      .read(permissionsVmProvider.notifier)
                                      .grantAllDemo();
                                },
                                child: const Text('ALLOW ALL'),
                              )
                            : null,
                      ),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.18,
                        children: [
                          for (final (key, icon, label) in _items)
                            _PermissionTile(
                              icon: icon,
                              label: label,
                              granted: perms.isGranted(key),
                              onTap: () async {
                                StudioHaptics.tick(enabled: haptics);
                                final ok = await ref
                                    .read(permissionsVmProvider.notifier)
                                    .request(key);
                                if (ok) {
                                  StudioHaptics.success(enabled: haptics);
                                }
                              },
                            ),
                        ],
                      ),
                      if (supportsOverlay && perms.ime) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              StudioHaptics.tick(enabled: haptics);
                              ref
                                  .read(permissionsVmProvider.notifier)
                                  .openImePicker();
                            },
                            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                            label: const Text('SWITCH KEYBOARD'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: () {
                            StudioHaptics.tick(enabled: haptics);
                            ref
                                .read(appStageVmProvider.notifier)
                                .completePermissions();
                          },
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Done'),
                        ),
                      ),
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

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.label,
    required this.granted,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: granted ? s.sage.withValues(alpha: 0.45) : s.hairline,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 22, color: granted ? s.sage : s.ink),
                  const Spacer(),
                  TallyDot(color: granted ? s.sage : s.hairline, size: 8),
                ],
              ),
              const Spacer(),
              Text(label, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                granted ? 'ON' : 'TAP TO ENABLE',
                style: StudioTheme.monoStyle.copyWith(
                  color: granted ? s.sage : s.vermilion,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
