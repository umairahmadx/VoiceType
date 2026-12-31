import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import '../widgets/studio_components.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.studio;
    final settings = ref.watch(settingsVmProvider);
    final overlay = ref.watch(overlayVmProvider);
    final perms = ref.watch(permissionsVmProvider);
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final haptics = settings.hapticsEnabled;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StudioGroupLabel(text: 'Theme'),
                SegmentedButton<AppThemePreference>(
                  segments: const [
                    ButtonSegment(
                      value: AppThemePreference.system,
                      icon: Icon(Icons.brightness_auto_rounded, size: 16),
                      label: Text('AUTO'),
                    ),
                    ButtonSegment(
                      value: AppThemePreference.light,
                      icon: Icon(Icons.light_mode_rounded, size: 16),
                      label: Text('PAPER'),
                    ),
                    ButtonSegment(
                      value: AppThemePreference.dark,
                      icon: Icon(Icons.dark_mode_rounded, size: 16),
                      label: Text('DARK'),
                    ),
                  ],
                  selected: {settings.themePreference},
                  onSelectionChanged: (sel) {
                    StudioHaptics.tick(enabled: haptics);
                    ref
                        .read(settingsVmProvider.notifier)
                        .setThemePreference(sel.first);
                  },
                ),
                const SizedBox(height: 18),

                const StudioGroupLabel(text: 'Controls'),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        dense: true,
                        secondary: const Icon(Icons.vibration_rounded, size: 20),
                        title: const Text('Haptic feedback'),
                        value: settings.hapticsEnabled,
                        onChanged: (v) {
                          ref
                              .read(settingsVmProvider.notifier)
                              .setHapticsEnabled(v);
                          if (v) StudioHaptics.tick(enabled: true);
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        dense: true,
                        secondary: const Icon(Icons.abc_rounded, size: 20),
                        title: const Text('Hinglish transliteration'),
                        subtitle: const Text('Hindi → a–z'),
                        value: settings.engine.hinglishTransliterate,
                        onChanged: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(settingsVmProvider.notifier)
                              .setHinglishTransliterate(v);
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        dense: true,
                        secondary: const Icon(
                          Icons.picture_in_picture_alt_rounded,
                          size: 20,
                        ),
                        title: const Text('Floating Mic Bubble'),
                        value: overlay.isActive,
                        onChanged: overlay.isTransitioning
                            ? null
                            : (v) {
                                StudioHaptics.tick(enabled: haptics);
                                unawaited(
                                  ref
                                      .read(overlayVmProvider.notifier)
                                      .setEnabled(v),
                                );
                              },
                      ),
                      const Divider(height: 1),
                      _CompactSlider(
                        icon: Icons.aspect_ratio_rounded,
                        label: 'Bubble size',
                        valueLabel: '${settings.overlay.sizeDp.round()} dp',
                        value: settings.overlay.sizeDp,
                        min: 46,
                        max: 76,
                        divisions: 15,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setBubbleSize(v),
                      ),
                      const Divider(height: 1),
                      _CompactSlider(
                        icon: Icons.opacity_rounded,
                        label: 'Opacity',
                        valueLabel:
                            '${(settings.overlay.opacity * 100).round()}%',
                        value: settings.overlay.opacity,
                        min: 0.55,
                        max: 1.0,
                        divisions: 9,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setBubbleOpacity(v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        dense: true,
                        secondary: const Icon(Icons.dock_rounded, size: 20),
                        title: const Text('Edge snap'),
                        value: settings.overlay.snapToEdge,
                        onChanged: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(settingsVmProvider.notifier)
                              .setBubbleSnapToEdge(v);
                        },
                      ),
                      if (supportsOverlay) ...[
                        const Divider(height: 1),
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.keyboard_rounded, size: 20),
                          title: const Text('Switch Keyboard'),
                          trailing:
                              const Icon(Icons.chevron_right_rounded, size: 19),
                          onTap: () {
                            StudioHaptics.tick(enabled: haptics);
                            unawaited(
                              ref
                                  .read(permissionsVmProvider.notifier)
                                  .openImePicker(),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                const StudioGroupLabel(text: 'TinyASR Engine'),
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Second-pass beam width',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 10),
                            SegmentedButton<int>(
                              segments: const [
                                ButtonSegment(
                                  value: 1,
                                  label: Text('1 · Fast'),
                                ),
                                ButtonSegment(
                                  value: 4,
                                  label: Text('4 · Accurate'),
                                ),
                              ],
                              selected: {settings.engine.beamWidth},
                              onSelectionChanged: (sel) {
                                StudioHaptics.tick(enabled: haptics);
                                ref
                                    .read(settingsVmProvider.notifier)
                                    .setBeamWidth(sel.first);
                              },
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      _CompactSlider(
                        icon: Icons.memory_rounded,
                        label: 'CPU threads',
                        valueLabel: '${settings.engine.cpuThreads}',
                        value: settings.engine.cpuThreads.toDouble(),
                        min: 1,
                        max: 4,
                        divisions: 3,
                        onChanged: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(settingsVmProvider.notifier)
                              .setCpuThreads(v.round());
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        dense: true,
                        secondary:
                            const Icon(Icons.wrap_text_rounded, size: 20),
                        title: const Text('Auto paragraphs'),
                        subtitle: const Text('tinypar · 0.7 MB'),
                        value: settings.engine.useTinyPar,
                        onChanged: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(settingsVmProvider.notifier)
                              .setUseTinyPar(v);
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        dense: true,
                        secondary:
                            const Icon(Icons.battery_saver_rounded, size: 20),
                        title: const Text('Low-CPU mode'),
                        value: settings.engine.lowCpuMode,
                        onChanged: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(settingsVmProvider.notifier)
                              .setLowCpuMode(v);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                const StudioGroupLabel(text: 'System'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.shield_outlined, size: 20),
                        title: const Text('Permissions'),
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
                            const Icon(Icons.chevron_right_rounded, size: 19),
                          ],
                        ),
                        onTap: () {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(appStageVmProvider.notifier)
                              .openPermissions();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading:
                            const Icon(Icons.play_circle_outline, size: 20),
                        title: const Text('Intro'),
                        trailing:
                            const Icon(Icons.chevron_right_rounded, size: 19),
                        onTap: () {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(appStageVmProvider.notifier)
                              .openOnboarding();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading:
                            const Icon(Icons.info_outline_rounded, size: 20),
                        title: const Text('Licenses'),
                        subtitle: const Text('Apache-2.0 · MIT'),
                        onTap: () => showAboutDialog(
                          context: context,
                          applicationName: 'VoiceType',
                          applicationVersion: '2.2.0',
                          applicationLegalese:
                              'Apache License 2.0\n\nTinyASR: dkaraush/tinyasr (Apache-2.0)\nHinglish model: Hithere07/vani-tinyasr-en-hi-te-roman (Apache-2.0)\nVAD: Silero VAD (MIT)',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactSlider extends StatelessWidget {
  const _CompactSlider({
    required this.icon,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 2),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: s.muted),
              const SizedBox(width: 12),
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const Spacer(),
              Text(
                valueLabel,
                style: StudioTheme.monoStyle.copyWith(
                  color: s.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
