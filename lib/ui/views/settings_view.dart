import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/settings_vm.dart';
import '../widgets/studio_layout.dart';
import '../widgets/voice_controls.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsVmProvider);
    final listening = ref.watch(
      dictationVmProvider.select((d) => d.isListening),
    );
    final vm = ref.read(settingsVmProvider.notifier);
    final perms = ref.watch(permissionsVmProvider);
    final stage = ref.read(appStageVmProvider.notifier);
    return StudioPage(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const PageTitle('Settings'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(3, 5, 0, 12),
                  child: _AppearanceTitle(),
                ),
                _Themes(
                  preference: settings.themePreference,
                  onChange: (v) {
                    feedbackTick(ref);
                    vm.setThemePreference(v);
                  },
                ),
                const SectionHeading('Dictation'),
                RowGroup([
                  OptionRow(
                    Icons.vibration_rounded,
                    'Haptic feedback',
                    value: settings.hapticsEnabled,
                    onToggle: (v) {
                      vm.setHapticsEnabled(v);
                      if (v) StudioHaptics.tick(enabled: true);
                    },
                  ),
                  OptionRow(
                    Icons.translate_rounded,
                    'Hinglish',
                    subtitle: listening
                        ? 'Stop recording to change script'
                        : 'Write Hindi in Latin letters',
                    value: settings.engine.hinglishTransliterate,
                    onToggle: listening
                        ? null
                        : (v) {
                            feedbackTick(ref);
                            vm.setHinglishTransliterate(v);
                          },
                  ),
                  OptionRow(
                    Icons.wrap_text_rounded,
                    'Auto paragraphs',
                    value: settings.engine.useTinyPar,
                    onToggle: (v) {
                      feedbackTick(ref);
                      vm.setUseTinyPar(v);
                    },
                  ),
                ]),
                const SectionHeading('Voice tools'),
                const VoiceTools(),
                const SectionHeading('System'),
                RowGroup([
                  OptionRow(
                    Icons.shield_outlined,
                    'Permissions',
                    accessory: Text(
                      '${perms.grantedCount}/4',
                      style: TextStyle(
                        fontSize: 14,
                        color: perms.grantedCount == 4
                            ? context.studio.sage
                            : context.studio.muted,
                      ),
                    ),
                    onTap: () => openOutsideRecorder(
                      ref,
                      'permissions',
                      stage.openPermissions,
                    ),
                  ),
                  OptionRow(
                    Icons.play_circle_outline_rounded,
                    'Replay intro',
                    onTap: () => openOutsideRecorder(
                      ref,
                      'the intro',
                      stage.openOnboarding,
                    ),
                  ),
                  OptionRow(
                    Icons.info_outline_rounded,
                    'About VoiceType',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'VoiceType',
                      applicationLegalese: 'Apache License 2.0\n\nTinyASR and Vani (Apache 2.0)\nSilero VAD (MIT)\nDM Sans (SIL Open Font License)',
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceTitle extends StatelessWidget {
  const _AppearanceTitle();
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      'Appearance',
      style: TextStyle(
        color: context.studio.muted,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Themes extends StatelessWidget {
  const _Themes({required this.preference, required this.onChange});
  final AppThemePreference preference;
  final ValueChanged<AppThemePreference> onChange;
  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (value, name) in [
          (AppThemePreference.system, 'System'),
          (AppThemePreference.light, 'Light'),
          (AppThemePreference.dark, 'Dark'),
        ]) ...[
          if (value != AppThemePreference.system) const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              selected: preference == value,
              button: true,
              inMutuallyExclusiveGroup: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onChange(value),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 82,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          width: 2,
                          color: preference == value
                              ? s.vermilion
                              : Colors.transparent,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CustomPaint(
                          painter: _ThemeSample(value),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: preference == value
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: preference == value ? s.vermilion : s.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A miniature of the recorder. The system option shows both appearances.
class _ThemeSample extends CustomPainter {
  const _ThemeSample(this.preference);
  final AppThemePreference preference;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final brush = Paint();
    void scene(bool light) {
      final ink = light ? const Color(0xFFB7B9C2) : const Color(0xFF62636A);
      canvas.drawRect(
        Offset.zero & size,
        brush
          ..color = light ? const Color(0xFFEEEDF1) : const Color(0xFF2A2B30),
      );
      void rect(
        double x,
        double y,
        double width,
        double height,
        double radius,
        Color color,
      ) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, width, height),
            Radius.circular(radius),
          ),
          brush..color = color,
        );
      }

      rect(
        w * .14,
        11,
        w * .72,
        28,
        5,
        light ? Colors.white : const Color(0xFF424349),
      );
      rect(w * .22, 19, w * .49, 4, 2, ink);
      rect(w * .22, 27, w * .32, 4, 2, ink);
      for (final x in [.27, .73]) {
        canvas.drawCircle(
          Offset(w * x, h - 16),
          4,
          brush..color = ink.withValues(alpha: .72),
        );
      }
      canvas.drawCircle(
        Offset(w / 2, h - 16),
        8,
        brush..color = const Color(0xFFFF7255),
      );
    }

    scene(preference != AppThemePreference.dark);
    if (preference == AppThemePreference.system) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(w / 2, 0, w / 2, h));
      scene(false);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ThemeSample oldDelegate) =>
      oldDelegate.preference != preference;
}
