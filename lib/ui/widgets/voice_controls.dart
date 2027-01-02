import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import 'studio_layout.dart';

void feedbackTick(WidgetRef ref) {
  StudioHaptics.tick(enabled: ref.read(settingsVmProvider).hapticsEnabled);
}

/// Keep a stop action available until the user agrees to leave the recorder.
Future<void> openOutsideRecorder(
  WidgetRef ref,
  String destination,
  FutureOr<void> Function() open,
) async {
  feedbackTick(ref);
  if (ref.read(dictationVmProvider).isListening) {
    final context = ref.context;
    final agreed = await confirmAction(
      context,
      title: 'Stop recording?',
      body:
          'Opening $destination will stop this recording. Your transcript will stay available.',
      action: 'Stop and continue',
    );
    if (!context.mounted || !agreed) return;
    if (ref.read(dictationVmProvider).isListening) {
      ref.read(dictationVmProvider.notifier).stop();
    }
  }
  await open();
}

Future<void> switchKeyboard(WidgetRef ref) =>
    openOutsideRecorder(ref, 'keyboard settings', () async {
      if (!ref.read(overlayRepositoryProvider).supportsSystemOverlay) {
        ref.read(appStageVmProvider.notifier).openPermissions();
        return;
      }
      final model = ref.read(permissionsVmProvider.notifier);
      if (ref.read(permissionsVmProvider).ime) {
        await model.openImePicker();
      } else {
        await model.request(PermissionKey.ime);
      }
    });

/// Used both in Settings and in the recorder's quick controls.
class VoiceTools extends ConsumerWidget {
  const VoiceTools({this.quick = false, super.key});
  final bool quick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final floating = ref.watch(overlayVmProvider.select((v) => v.isActive));
    final engine = ref.watch(settingsVmProvider.select((v) => v.engine));
    final ime = ref.watch(permissionsVmProvider.select((v) => v.ime));
    final style = Theme.of(context).textTheme.bodySmall;
    return RowGroup([
      OptionRow(
        Icons.picture_in_picture_alt_rounded,
        'Floating mic',
        accessory: Text(floating ? 'On' : 'Off', style: style),
        onTap: () => showStudioSheet<void>(
          context,
          'Floating mic',
          const _BubbleOptions(),
        ),
      ),
      if (!quick)
        OptionRow(
          Icons.keyboard_outlined,
          ime ? 'Switch keyboard' : 'Enable keyboard',
          onTap: () => switchKeyboard(ref),
        ),
      OptionRow(
        Icons.menu_book_rounded,
        'Custom words',
        accessory: engine.contextBiasing.trim().isEmpty
            ? null
            : Icon(Icons.check_rounded, color: context.studio.sage, size: 19),
        onTap: () =>
            showStudioSheet<void>(context, 'Custom words', const _Vocabulary()),
      ),
      OptionRow(
        Icons.speed_rounded,
        'Recognition',
        accessory: Text(
          engine.beamWidth == 4 ? 'Accurate' : 'Fast',
          style: style,
        ),
        onTap: () => showStudioSheet<void>(
          context,
          'Recognition',
          const _EngineOptions(),
        ),
      ),
    ]);
  }
}

class _BubbleOptions extends ConsumerWidget {
  const _BubbleOptions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overlay = ref.watch(overlayVmProvider);
    final vm = ref.read(overlayVmProvider.notifier);
    final android = ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final config = ref.watch(settingsVmProvider.select((v) => v.overlay));
    final model = ref.read(settingsVmProvider.notifier);
    final s = context.studio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          android
              ? 'Dictate over other apps. The mic hides while VoiceType is open.'
              : 'Preview the bubble in VoiceType. Using it over other apps requires Android.',
          style: TextStyle(color: s.muted),
        ),
        const SizedBox(height: 14),
        OptionRow(
          Icons.mic_none_rounded,
          android ? 'Show over other apps' : 'Preview floating mic',
          value: overlay.isActive,
          onToggle: overlay.isTransitioning
              ? null
              : (value) {
                  feedbackTick(ref);
                  if (android) {
                    unawaited(vm.setEnabled(value));
                  } else {
                    vm.setSimulatorVisible(value);
                  }
                },
        ),
        if (overlay.errorMessage case final message?)
          Text(message, style: TextStyle(color: s.vermilion)),
        if (overlay.isActive) ...[
          const Divider(),
          const SizedBox(height: 12),
          Center(
            child: Opacity(
              opacity: config.opacity,
              child: Container(
                height: config.sizeDp,
                width: config.sizeDp,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: StudioPalette.dark.canvas,
                  border: Border.all(color: StudioPalette.dark.hairline),
                ),
                child: Icon(
                  Icons.mic_rounded,
                  size: config.sizeDp * .48,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          _Slider(
            'Size',
            '${config.sizeDp.round()} dp',
            config.sizeDp,
            46,
            76,
            15,
            model.setBubbleSize,
          ),
          _Slider(
            'Opacity',
            '${(config.opacity * 100).round()}%',
            config.opacity,
            .55,
            1,
            9,
            model.setBubbleOpacity,
          ),
          OptionRow(
            Icons.align_horizontal_right_rounded,
            'Snap to edge',
            value: config.snapToEdge,
            onToggle: model.setBubbleSnapToEdge,
          ),
        ],
      ],
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider(
    this.label,
    this.formatted,
    this.value,
    this.min,
    this.max,
    this.steps,
    this.onChanged,
  );
  final String label;
  final String formatted;
  final double value;
  final double min;
  final double max;
  final int steps;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(formatted, style: TextStyle(color: context.studio.muted)),
          ],
        ),
        Semantics(
          label: label,
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: steps,
            semanticFormatterCallback: (_) => formatted,
            onChanged: onChanged,
          ),
        ),
      ],
    ),
  );
}

class _EngineOptions extends ConsumerWidget {
  const _EngineOptions();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(settingsVmProvider.select((v) => v.engine));
    final model = ref.read(settingsVmProvider.notifier);
    final native = ref.watch(nativeEngineStatusProvider);
    final android = ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final s = context.studio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Choose how much time to spend refining your words after you speak.',
          style: TextStyle(color: s.muted),
        ),
        const SizedBox(height: 14),
        for (final (width, label, hint) in [
          (1, 'Fast', 'Beam width 1'),
          (4, 'Accurate', 'Beam width 4'),
        ])
          ListTile(
            selected: engine.beamWidth == width,
            selectedColor: s.vermilion,
            selectedTileColor: s.vermilionSoft,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Text(label),
            subtitle: Text(hint),
            trailing: Icon(
              engine.beamWidth == width
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
            ),
            onTap: () {
              feedbackTick(ref);
              model.setBeamWidth(width);
            },
          ),
        const SizedBox(height: 6),
        _Slider(
          'CPU threads',
          '${engine.cpuThreads}',
          engine.cpuThreads.toDouble(),
          1,
          4,
          3,
          (v) => model.setCpuThreads(v.round()),
        ),
        OptionRow(
          Icons.battery_saver_outlined,
          'Low-CPU mode',
          value: engine.lowCpuMode,
          onToggle: model.setLowCpuMode,
        ),
        const Divider(),
        const SizedBox(height: 16),
        Text(
          !android
              ? 'TinyASR · Android required for live speech'
              : native.loaded
              ? 'TinyASR v${native.version} · 16 kHz'
              : native.error ?? 'TinyASR unavailable',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Vocabulary extends ConsumerStatefulWidget {
  const _Vocabulary();
  @override
  ConsumerState<_Vocabulary> createState() => _VocabularyState();
}

class _VocabularyState extends ConsumerState<_Vocabulary> {
  late final _input = TextEditingController(
    text: ref.read(settingsVmProvider).engine.contextBiasing,
  );
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Add names or terms you often dictate, separated by commas.'),
      const SizedBox(height: 14),
      TextField(
        controller: _input,
        minLines: 2,
        maxLines: 5,
        decoration: InputDecoration(
          filled: true,
          fillColor: context.studio.canvas,
          hintText: 'VoiceType, Mumbai, TinyASR',
        ),
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: () {
          ref
              .read(settingsVmProvider.notifier)
              .setContextBiasing(_input.text.trim());
          Navigator.pop(context);
        },
        child: const Text('Save words'),
      ),
    ],
  );
}
