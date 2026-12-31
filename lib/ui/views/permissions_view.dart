import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';

class PermissionsView extends ConsumerWidget {
  const PermissionsView({super.key});

  static const _items = [
    _PermissionMeta(
      key: PermissionKey.microphone,
      icon: Icons.mic_rounded,
      title: 'Microphone Access',
      androidPermission: 'RECORD_AUDIO',
      description:
          'Captures 16 kHz mono PCM audio for offline TinyASR transcription. Audio is never uploaded anywhere.',
      requiredForCore: true,
    ),
    _PermissionMeta(
      key: PermissionKey.overlay,
      icon: Icons.picture_in_picture_alt_rounded,
      title: 'Display Over Other Apps',
      androidPermission: 'SYSTEM_ALERT_WINDOW',
      description:
          'Renders the draggable Extension Flow Button so you can tap and speak over WhatsApp, Mail, or any app.',
      requiredForCore: true,
    ),
    _PermissionMeta(
      key: PermissionKey.ime,
      icon: Icons.keyboard_alt_rounded,
      title: 'VoiceType Voice Keyboard (IME)',
      androidPermission: 'BIND_INPUT_METHOD',
      description:
          'Play-Protect-safe keyboard that types spoken TinyASR text directly into any app with zero Accessibility shortcut button.',
      requiredForCore: true,
    ),
    _PermissionMeta(
      key: PermissionKey.notifications,
      icon: Icons.notifications_active_rounded,
      title: 'Foreground Service Notification',
      androidPermission: 'POST_NOTIFICATIONS',
      description:
          'Keeps the single floating mic bubble alive across all apps on Android 14+ with a clear active-mic indicator.',
      requiredForCore: false,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final perms = ref.watch(permissionsVmProvider);
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions'),
        actions: [
          if (!supportsOverlay)
            TextButton.icon(
              onPressed: () =>
                  ref.read(permissionsVmProvider.notifier).grantAllDemo(),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Allow All (Demo)'),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_rounded, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '100% On-Device Privacy Guarantee',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              supportsOverlay
                                  ? 'VoiceType refreshes permissions automatically when you return from Settings. Audio never leaves your phone.'
                                  : 'Running on Web/Desktop preview. Native system-wide overlays run on Android (iOS requires a Custom Keyboard Extension).',
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Setup Progress',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${perms.grantedCount} / ${_items.length} granted',
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: perms.grantedCount / _items.length,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 18),
                for (final item in _items) ...[
                  _PermissionCard(
                    meta: item,
                    granted: perms.isGranted(item.key),
                    onGrant: () =>
                        ref.read(permissionsVmProvider.notifier).request(item.key),
                    onSecondaryAction: item.key == PermissionKey.ime &&
                            supportsOverlay &&
                            perms.ime
                        ? () => ref
                            .read(permissionsVmProvider.notifier)
                            .openImePicker()
                        : null,
                    secondaryLabel:
                        item.key == PermissionKey.ime ? 'Switch Keyboard' : null,
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: () => ref
                        .read(appStageVmProvider.notifier)
                        .completePermissions(),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      perms.allCoreGranted
                          ? 'Open VoiceType Studio'
                          : 'Continue to Studio (Test Mode)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () =>
                        ref.read(appStageVmProvider.notifier).openOnboarding(),
                    child: const Text('Back to Onboarding'),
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
    required this.icon,
    required this.title,
    required this.androidPermission,
    required this.description,
    required this.requiredForCore,
  });

  final PermissionKey key;
  final IconData icon;
  final String title;
  final String androidPermission;
  final String description;
  final bool requiredForCore;
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.meta,
    required this.granted,
    required this.onGrant,
    this.onSecondaryAction,
    this.secondaryLabel,
  });

  final _PermissionMeta meta;
  final bool granted;
  final VoidCallback onGrant;
  final VoidCallback? onSecondaryAction;
  final String? secondaryLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: granted
              ? scheme.primary.withValues(alpha: 0.5)
              : scheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: granted
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                granted ? Icons.check_rounded : meta.icon,
                color: granted ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        meta.title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (meta.requiredForCore)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Required',
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta.androidPermission,
                    style: textTheme.labelSmall?.copyWith(
                      fontFamily: 'monospace',
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    meta.description,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.38,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (onSecondaryAction != null && secondaryLabel != null)
                          OutlinedButton.icon(
                            onPressed: onSecondaryAction,
                            icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                            label: Text(secondaryLabel!),
                          ),
                        if (granted)
                          Chip(
                            avatar: Icon(
                              Icons.verified_rounded,
                              size: 16,
                              color: scheme.primary,
                            ),
                            label: const Text('Granted'),
                            visualDensity: VisualDensity.compact,
                          )
                        else
                          FilledButton.tonal(
                            onPressed: onGrant,
                            child: const Text('Grant Permission'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
