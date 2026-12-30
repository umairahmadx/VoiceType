import 'package:material_ui/material_ui.dart';

import '../models/app_state.dart';
import '../platform/overlay_bridge.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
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
                // Floating Extension Flow Button section
                _SectionHeader(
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
                          OverlayBridge.supportsSystemOverlay
                              ? 'Starts ForegroundService + SYSTEM_ALERT_WINDOW overlay'
                              : 'Launches the draggable in-app simulator bubble',
                        ),
                        value: c.floatingButtonEnabled || c.showInAppBubbleSimulator,
                        onChanged: (v) => c.setFloatingButtonEnabled(v),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          children: [
                            const Text('Bubble Size'),
                            const Spacer(),
                            Text('${c.bubbleSizeDp.round()} dp'),
                          ],
                        ),
                      ),
                      Slider(
                        value: c.bubbleSizeDp,
                        min: 46,
                        max: 76,
                        divisions: 15,
                        onChanged: c.setBubbleSize,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: Row(
                          children: [
                            const Text('Opacity'),
                            const Spacer(),
                            Text('${(c.bubbleOpacity * 100).round()}%'),
                          ],
                        ),
                      ),
                      Slider(
                        value: c.bubbleOpacity,
                        min: 0.55,
                        max: 1.0,
                        divisions: 9,
                        onChanged: c.setBubbleOpacity,
                      ),
                      SwitchListTile(
                        title: const Text('Snap to screen edge'),
                        value: c.bubbleSnapToEdge,
                        onChanged: c.setBubbleSnapToEdge,
                      ),
                      SwitchListTile(
                        title: const Text('Clipboard paste fallback'),
                        subtitle: const Text(
                          'Falls back to ACTION_PASTE if an app blocks ACTION_SET_TEXT',
                        ),
                        value: c.autoPasteFallback,
                        onChanged: c.setAutoPasteFallback,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // TinyASR Engine Tuning
                _SectionHeader(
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
                        value: c.autoDetectLanguage,
                        onChanged: c.setAutoDetectLanguage,
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Auto paragraph breaks (tinypar)'),
                        subtitle: const Text(
                          'Adds ~700 KB formatter for transcripts >300 chars',
                        ),
                        value: c.useTinyPar,
                        onChanged: c.setUseTinyPar,
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Low-CPU mode'),
                        subtitle: const Text(
                          'Reduces background decoding load on older devices',
                        ),
                        value: c.lowCpuMode,
                        onChanged: c.setLowCpuMode,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Second-pass beam width'),
                        subtitle: const Text(
                          '4 = highest accuracy · 1 = fastest greedy',
                        ),
                        trailing: SegmentedButton<int>(
                          segments: const [
                            ButtonSegment(value: 1, label: Text('1')),
                            ButtonSegment(value: 4, label: Text('4')),
                          ],
                          selected: {c.beamWidth},
                          onSelectionChanged: (s) => c.setBeamWidth(s.first),
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          children: [
                            const Text('Big-core CPU threads'),
                            const Spacer(),
                            Text('${c.cpuThreads} threads'),
                          ],
                        ),
                      ),
                      Slider(
                        value: c.cpuThreads.toDouble(),
                        min: 1,
                        max: 4,
                        divisions: 3,
                        onChanged: (v) => c.setCpuThreads(v.round()),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Text(
                          'Tip: On Android, pin the worker thread to the phone\'s big cores (cpu_capacity >= 90% of max) for fastest TinyASR inference.',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Appearance & Setup shortcuts
                _SectionHeader(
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
                      ListTile(
                        leading: const Icon(Icons.palette_outlined),
                        title: const Text('Theme'),
                        trailing: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto, size: 16),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                            ),
                          ],
                          selected: {c.themeMode},
                          onSelectionChanged: (s) => c.setThemeMode(s.first),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.security_rounded),
                        title: const Text('Permissions Checklist'),
                        subtitle: Text(
                          '${c.permissions.grantedCount} / 4 granted',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: c.reopenPermissions,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.slideshow_rounded),
                        title: const Text('Replay Onboarding'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: c.reopenOnboarding,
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
                          applicationVersion: '1.0.0',
                          applicationLegalese:
                              'Apache License 2.0\n\nSpeech engine: Telegram TinyASR (dkaraush/tinyasr, Apache-2.0)\nModels: TelegramMessenger/TinyASR (YODAS v3, CC BY 3.0)\nVAD: Silero VAD (MIT)\nUzbek collaboration: kotib.ai',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Text(
                    'Platform Note: Android supports system-wide floating bubbles via SYSTEM_ALERT_WINDOW + AccessibilityService. iOS restricts floating overlays across apps, so iOS support uses a Custom Keyboard Extension instead.',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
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
