import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../widgets/studio_components.dart';

class PermissionsView extends ConsumerWidget {
  const PermissionsView({super.key});

  static const _items = [
    _PermissionMeta(
      key: PermissionKey.microphone,
      title: 'Microphone Access',
      androidPermission: 'RECORD_AUDIO',
      description: 'Captures 16 kHz mono audio locally. Never uploaded.',
      requiredForCore: true,
    ),
    _PermissionMeta(
      key: PermissionKey.overlay,
      title: 'Display Over Other Apps',
      androidPermission: 'SYSTEM_ALERT_WINDOW',
      description: 'Shows the single floating mic button above every app.',
      requiredForCore: true,
    ),
    _PermissionMeta(
      key: PermissionKey.ime,
      title: 'VoiceType Voice Keyboard (IME)',
      androidPermission: 'BIND_INPUT_METHOD',
      description:
          'Play-Protect-safe direct typing without AccessibilityService.',
      requiredForCore: true,
    ),
    _PermissionMeta(
      key: PermissionKey.notifications,
      title: 'Foreground Notification',
      androidPermission: 'POST_NOTIFICATIONS',
      description: 'Keeps the floating mic active on Android 14+.',
      requiredForCore: false,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.studio;
    final perms = ref.watch(permissionsVmProvider);
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;

    return Scaffold(
      backgroundColor: s.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                StudioHeaderBar(
                  indexLabel: '01',
                  title: 'Permissions',
                  trailing: Text(
                    '${perms.grantedCount} / ${_items.length}',
                    style: StudioTheme.monoStyle.copyWith(
                      color: perms.allCoreGranted ? s.sage : s.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F5F1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: s.hairline),
                          ),
                          child: AspectRatio(
                            aspectRatio: 16 / 7.2,
                            child: Image.asset(
                              'assets/images/hero_permissions_switch.jpg',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'System access,\nstrictly local.',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontSize: 26,
                              letterSpacing: -0.9,
                              height: 1.08,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        supportsOverlay
                            ? 'Permissions refresh automatically when you return from Settings.'
                            : 'Preview mode — native Android overlays require the APK.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 18),
                      StudioGroupLabel(
                        text: 'Hardware & OS Channels',
                        trailing: !supportsOverlay
                            ? GestureDetector(
                                onTap: () => ref
                                    .read(permissionsVmProvider.notifier)
                                    .grantAllDemo(),
                                child: Text(
                                  'ALLOW ALL (DEMO)',
                                  style: StudioTheme.monoStyle.copyWith(
                                    color: s.vermilion,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      StudioPanel(
                        child: Column(
                          children: [
                            for (var i = 0; i < _items.length; i++) ...[
                              _PermissionRow(
                                meta: _items[i],
                                granted: perms.isGranted(_items[i].key),
                                onGrant: () => ref
                                    .read(permissionsVmProvider.notifier)
                                    .request(_items[i].key),
                                onSwitchIme:
                                    _items[i].key == PermissionKey.ime &&
                                            supportsOverlay &&
                                            perms.ime
                                        ? () => ref
                                            .read(
                                              permissionsVmProvider.notifier,
                                            )
                                            .openImePicker()
                                        : null,
                              ),
                              if (i < _items.length - 1)
                                Divider(height: 1, color: s.hairline),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: s.ink,
                            foregroundColor: s.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () => ref
                              .read(appStageVmProvider.notifier)
                              .completePermissions(),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                perms.allCoreGranted
                                    ? 'Open VoiceType Studio'
                                    : 'Continue to Studio',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 17),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => ref
                              .read(appStageVmProvider.notifier)
                              .openOnboarding(),
                          child: Text(
                            'BACK TO INTRO',
                            style: StudioTheme.monoStyle.copyWith(
                              color: s.muted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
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

class _PermissionMeta {
  const _PermissionMeta({
    required this.key,
    required this.title,
    required this.androidPermission,
    required this.description,
    required this.requiredForCore,
  });

  final PermissionKey key;
  final String title;
  final String androidPermission;
  final String description;
  final bool requiredForCore;
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.meta,
    required this.granted,
    required this.onGrant,
    this.onSwitchIme,
  });

  final _PermissionMeta meta;
  final bool granted;
  final VoidCallback onGrant;
  final VoidCallback? onSwitchIme;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          TallyDot(
            color: granted ? s.sage : s.hairline,
            size: 8,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  meta.androidPermission,
                  style: StudioTheme.monoStyle.copyWith(
                    color: s.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  meta.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (granted)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: s.sageSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'ON',
                    style: StudioTheme.monoStyle.copyWith(
                      color: s.sage,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: s.ink,
                    side: BorderSide(color: s.ink.withValues(alpha: 0.3)),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: onGrant,
                  child: const Text(
                    'Enable',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              if (onSwitchIme != null) ...[
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: onSwitchIme,
                  child: Text(
                    'SWITCH KB',
                    style: StudioTheme.monoStyle.copyWith(
                      color: s.vermilion,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
