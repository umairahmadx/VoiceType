import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsVmProvider);
    final overlay = ref.watch(overlayVmProvider);
    final perms = ref.watch(permissionsVmProvider);
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SectionHeader(
                  icon: Icons.bubble_chart_rounded,
                  title: 'Floating Extension Flow Button',
                ),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          'Enable Floating Mic Bubble',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          overlay.mode == OverlayMode.systemOverlay
                              ? 'Active: Android system overlay'
                              : overlay.mode == OverlayMode.simulator
                                  ? 'Active: In-app preview simulator'
                                  : supportsOverlay
                                      ? 'Starts ForegroundService + SYSTEM_ALERT_WINDOW overlay'
                                      : 'Launches the draggable in-app simulator bubble',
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
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: scheme.error,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  overlay.errorMessage!,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.error,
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
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          children: [
                            const Text('Bubble Size'),
                            const Spacer(),
                            Text('${settings.overlay.sizeDp.round()} dp'),
                          ],
                        ),
                      ),
                      Slider(
                        value: settings.overlay.sizeDp,
                        min: 46,
                        max: 76,
                        divisions: 15,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setBubbleSize(v),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: Row(
                          children: [
                            const Text('Opacity'),
                            const Spacer(),
                            Text('${(settings.overlay.opacity * 100).round()}%'),
                          ],
                        ),
                      ),
                      Slider(
                        value: settings.overlay.opacity,
                        min: 0.55,
                        max: 1.0,
                        divisions: 9,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setBubbleOpacity(v),
                      ),
                      SwitchListTile(
                        title: const Text('Snap to screen edge'),
                        value: settings.overlay.snapToEdge,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setBubbleSnapToEdge(v),
                      ),
                      SwitchListTile(
                        title: const Text('Clipboard fallback'),
                        subtitle: const Text(
                          'Copies spoken text to clipboard when VoiceType Keyboard is not active',
                        ),
                        value: settings.overlay.autoPasteFallback,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setAutoPasteFallback(v),
                      ),
                      if (supportsOverlay) ...[
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.keyboard_alt_outlined),
                          title: const Text('Switch to VoiceType Keyboard'),
                          subtitle: const Text(
                            'Opens Android input method picker for direct typing in any app',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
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
                const SizedBox(height: 18),
                const _SectionHeader(
                  icon: Icons.memory_rounded,
                  title: 'TinyASR Engine (C API v10)',
                ),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Auto-detect language (tinylid)'),
                        subtitle: const Text(
                          'Adds ~4 MiB Whisper-tiny 4-bit LID gated by Silero VAD',
                        ),
                        value: settings.engine.autoDetectLanguage,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setAutoDetectLanguage(v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Auto paragraph breaks (tinypar)'),
                        subtitle: const Text(
                          'Adds ~700 KB formatter for transcripts >300 chars',
                        ),
                        value: settings.engine.useTinyPar,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setUseTinyPar(v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Low-CPU mode'),
                        subtitle: const Text(
                          'Reduces background decoding load on older devices',
                        ),
                        value: settings.engine.lowCpuMode,
                        onChanged: (v) => ref
                            .read(settingsVmProvider.notifier)
                            .setLowCpuMode(v),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Second-pass beam width',
                              style: textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '4 = highest accuracy · 1 = fastest greedy',
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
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
                              onSelectionChanged: (s) => ref
                                  .read(settingsVmProvider.notifier)
                                  .setBeamWidth(s.first),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          children: [
                            const Text('Big-core CPU threads'),
                            const Spacer(),
                            Text('${settings.engine.cpuThreads} threads'),
                          ],
                        ),
                      ),
                      Slider(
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
                const SizedBox(height: 18),
                const _SectionHeader(
                  icon: Icons.settings_suggest_rounded,
                  title: 'App & Open Source',
                ),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.palette_outlined,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Text('Theme', style: textTheme.bodyLarge),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SegmentedButton<AppThemePreference>(
                              segments: const [
                                ButtonSegment(
                                  value: AppThemePreference.system,
                                  icon: Icon(Icons.brightness_auto, size: 16),
                                  label: Text('Auto'),
                                ),
                                ButtonSegment(
                                  value: AppThemePreference.light,
                                  icon: Icon(Icons.light_mode_outlined, size: 16),
                                  label: Text('Light'),
                                ),
                                ButtonSegment(
                                  value: AppThemePreference.dark,
                                  icon: Icon(Icons.dark_mode_outlined, size: 16),
                                  label: Text('Dark'),
                                ),
                              ],
                              selected: {settings.themePreference},
                              onSelectionChanged: (s) => ref
                                  .read(settingsVmProvider.notifier)
                                  .setThemePreference(s.first),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.security_rounded),
                        title: const Text('Permissions Checklist'),
                        subtitle: Text('${perms.grantedCount} / 4 granted'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => ref
                            .read(appStageVmProvider.notifier)
                            .openPermissions(),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.slideshow_rounded),
                        title: const Text('Replay Onboarding'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => ref
                            .read(appStageVmProvider.notifier)
                            .openOnboarding(),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.code_rounded),
                        title: const Text('Open-Source Licenses & Attribution'),
                        subtitle: const Text(
                          'VoiceType & Telegram TinyASR (Apache-2.0) · Silero VAD (MIT)',
                        ),
                        trailing: const Icon(Icons.info_outline_rounded),
                        onTap: () => showAboutDialog(
                          context: context,
                          applicationName: 'VoiceType',
                          applicationVersion: '2.0.0',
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}
