import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StudioGroupLabel(text: 'Appearance'),
                StudioSegmentedControl<AppThemePreference>(
                  options: const [
                    (AppThemePreference.system, 'AUTO'),
                    (AppThemePreference.light, 'PAPER'),
                    (AppThemePreference.dark, 'OBSIDIAN'),
                  ],
                  selected: settings.themePreference,
                  onChanged: (v) => ref
                      .read(settingsVmProvider.notifier)
                      .setThemePreference(v),
                ),
                const SizedBox(height: 22),

                const StudioGroupLabel(text: 'Floating Button'),
                StudioPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        title: Text(
                          'Floating Mic Bubble',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          overlay.mode == OverlayMode.systemOverlay
                              ? 'Active system overlay'
                              : overlay.mode == OverlayMode.simulator
                                  ? 'Active preview puck'
                                  : supportsOverlay
                                      ? 'Single system button above all apps'
                                      : 'Preview mode on Web/Desktop',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        value: overlay.isActive,
                        onChanged: overlay.isTransitioning
                            ? null
                            : (v) => unawaited(
                                  ref
                                      .read(overlayVmProvider.notifier)
                                      .setEnabled(v),
                                ),
                      ),
                      if (overlay.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 12, 10),
                          child: Row(
                            children: [
                              TallyDot(color: s.vermilion, size: 6),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  overlay.errorMessage!,
                                  style: TextStyle(
                                    color: s.vermilion,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => ref
                                    .read(overlayVmProvider.notifier)
                                    .clearError(),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        ),
                      Divider(height: 1, color: s.hairline),
                      _SliderRow(
                        label: 'Bubble Size',
                        valueLabel: '${settings.overlay.sizeDp.round()} dp',
                        value: settings.overlay.sizeDp,
                        min: 46,
                        max: 76,
                        divisions: 15,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setBubbleSize(v),
                      ),
                      Divider(height: 1, color: s.hairline),
                      _SliderRow(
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
                      Divider(height: 1, color: s.hairline),
                      SwitchListTile(
                        title: Text(
                          'Snap to screen edge',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        value: settings.overlay.snapToEdge,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setBubbleSnapToEdge(v),
                      ),
                      Divider(height: 1, color: s.hairline),
                      SwitchListTile(
                        title: Text(
                          'Clipboard fallback',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          'Copies text if VoiceType Keyboard is inactive',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        value: settings.overlay.autoPasteFallback,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setAutoPasteFallback(v),
                      ),
                      if (supportsOverlay) ...[
                        Divider(height: 1, color: s.hairline),
                        ListTile(
                          title: Text(
                            'Switch to VoiceType Keyboard',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          subtitle: Text(
                            'Open Android input method picker',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: s.muted,
                          ),
                          onTap: () => unawaited(
                            ref
                                .read(permissionsVmProvider.notifier)
                                .openImePicker(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                const StudioGroupLabel(text: 'TinyASR Engine'),
                StudioPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        title: Text(
                          'Auto-detect language (tinylid)',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          '~4 MB Whisper-tiny 4-bit LID gated by VAD',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        value: settings.engine.autoDetectLanguage,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setAutoDetectLanguage(v),
                      ),
                      Divider(height: 1, color: s.hairline),
                      SwitchListTile(
                        title: Text(
                          'Auto paragraphs (tinypar)',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          '~0.7 MB formatter for long transcripts',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        value: settings.engine.useTinyPar,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setUseTinyPar(v),
                      ),
                      Divider(height: 1, color: s.hairline),
                      SwitchListTile(
                        title: Text(
                          'Low-CPU mode',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          'Lower background decode load on older phones',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        value: settings.engine.lowCpuMode,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setLowCpuMode(v),
                      ),
                      Divider(height: 1, color: s.hairline),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Second-pass beam width',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '4 = highest accuracy · 1 = fastest greedy',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            StudioSegmentedControl<int>(
                              options: const [
                                (1, '1 · Fast'),
                                (4, '4 · Accurate'),
                              ],
                              selected: settings.engine.beamWidth,
                              onChanged: (v) => ref
                                  .read(settingsVmProvider.notifier)
                                  .setBeamWidth(v),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: s.hairline),
                      _SliderRow(
                        label: 'Big-core CPU threads',
                        valueLabel: '${settings.engine.cpuThreads} threads',
                        value: settings.engine.cpuThreads.toDouble(),
                        min: 1,
                        max: 4,
                        divisions: 3,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setCpuThreads(v.round()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                const StudioGroupLabel(text: 'System & License'),
                StudioPanel(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(
                          'Permissions Checklist',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${perms.grantedCount} / 4',
                              style: StudioTheme.monoStyle.copyWith(
                                color: perms.allCoreGranted ? s.sage : s.muted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right_rounded, color: s.muted),
                          ],
                        ),
                        onTap: () => ref
                            .read(appStageVmProvider.notifier)
                            .openPermissions(),
                      ),
                      Divider(height: 1, color: s.hairline),
                      ListTile(
                        title: Text(
                          'Replay Intro',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        trailing:
                            Icon(Icons.chevron_right_rounded, color: s.muted),
                        onTap: () => ref
                            .read(appStageVmProvider.notifier)
                            .openOnboarding(),
                      ),
                      Divider(height: 1, color: s.hairline),
                      ListTile(
                        title: Text(
                          'Open-Source Licenses',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          'VoiceType · TinyASR (Apache-2.0) · Silero VAD (MIT)',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing:
                            Icon(Icons.info_outline_rounded, size: 19, color: s.muted),
                        onTap: () => showAboutDialog(
                          context: context,
                          applicationName: 'VoiceType',
                          applicationVersion: '2.1.0',
                          applicationLegalese:
                              'Apache License 2.0\n\nSpeech engine: Telegram TinyASR (dkaraush/tinyasr, Apache-2.0)\nModels: TelegramMessenger/TinyASR (YODAS v3, CC BY 3.0)\nNetworking: Dio\nState Management: Riverpod v3\nVAD: Silero VAD (MIT)',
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

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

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
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 4),
      child: Column(
        children: [
          Row(
            children: [
              Text(label, style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              Text(
                valueLabel,
                style: StudioTheme.monoStyle.copyWith(
                  color: s.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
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
