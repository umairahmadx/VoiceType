import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/tinyasr_catalog.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import '../widgets/oscilloscope_view.dart';
import '../widgets/studio_components.dart';

class TestLabView extends ConsumerStatefulWidget {
  const TestLabView({super.key});

  @override
  ConsumerState<TestLabView> createState() => _TestLabViewState();
}

class _TestLabViewState extends ConsumerState<TestLabView> {
  late final TextEditingController _contextController;

  @override
  void initState() {
    super.initState();
    _contextController = TextEditingController(
      text: ref.read(settingsVmProvider).engine.contextBiasing,
    );
  }

  @override
  void dispose() {
    _contextController.dispose();
    super.dispose();
  }

  String _formatTimestamp(double seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toStringAsFixed(1).padLeft(4, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final dictation = ref.watch(dictationVmProvider);
    final packs = ref.watch(packsVmProvider);
    final settings = ref.watch(settingsVmProvider);
    final overlay = ref.watch(overlayVmProvider);
    final perms = ref.watch(permissionsVmProvider);
    final nativeStatus = ref.watch(nativeEngineStatusProvider);
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final haptics = settings.hapticsEnabled;

    final lang = TinyAsrCatalog.languageByCode(packs.activeLanguageCode);
    final pack = TinyAsrCatalog.packById(lang.packId);
    final packInstalled = packs.isInstalled(pack.id);
    final packProgress = packs.downloadProgress[pack.id];
    final packError = packs.downloadErrors[pack.id];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Compact interactive status & language chip bar.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ActionChip(
                        avatar: Icon(
                          Icons.translate_rounded,
                          size: 15,
                          color: s.vermilion,
                        ),
                        label: Text(
                          '${lang.code.split('-').first.toUpperCase()} · ${lang.name}',
                        ),
                        onPressed: () {
                          StudioHaptics.tick(enabled: haptics);
                          ref.read(selectedTabVmProvider.notifier).select(1);
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: Icon(
                          Icons.abc_rounded,
                          size: 16,
                          color: settings.engine.hinglishTransliterate
                              ? s.surface
                              : s.muted,
                        ),
                        label: const Text('HINGLISH'),
                        selected: settings.engine.hinglishTransliterate,
                        onSelected: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(settingsVmProvider.notifier)
                              .setHinglishTransliterate(v);
                        },
                      ),
                      const SizedBox(width: 8),
                      Chip(
                        avatar: TallyDot(
                          color: nativeStatus.loaded ? s.sage : s.muted,
                          size: 7,
                        ),
                        label: Text(
                          !supportsOverlay
                              ? 'PREVIEW'
                              : nativeStatus.loaded
                                  ? 'V${nativeStatus.version}'
                                  : 'NO NATIVE',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                if (dictation.errorMessage != null) ...[
                  Card(
                    color: s.vermilionSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: s.vermilion.withValues(alpha: 0.4),
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      leading: TallyDot(color: s.vermilion, size: 7),
                      title: Text(
                        dictation.errorMessage!,
                        style: TextStyle(color: s.ink, fontSize: 12.5),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close_rounded, size: 17),
                        onPressed: () =>
                            ref.read(dictationVmProvider.notifier).clearError(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                if (!packInstalled) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.download_for_offline_outlined,
                                color: s.vermilion,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  pack.id,
                                  style: StudioTheme.monoStyle.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                '${pack.sizeMiB.toStringAsFixed(1)} MB',
                                style: StudioTheme.monoStyle.copyWith(
                                  color: s.muted,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (packError != null) ...[
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                packError,
                                style: TextStyle(
                                  color: s.vermilion,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (packProgress != null) ...[
                            LinearProgressIndicator(
                              value: packProgress,
                              minHeight: 5,
                              color: s.vermilion,
                              backgroundColor: s.surfaceSubtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Text(
                                  '${(packProgress * 100).round()}%',
                                  style: StudioTheme.monoStyle.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: s.muted,
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () {
                                    StudioHaptics.tick(enabled: haptics);
                                    ref
                                        .read(packsVmProvider.notifier)
                                        .cancelDownload(pack.id);
                                  },
                                  child: const Text('CANCEL'),
                                ),
                              ],
                            ),
                          ] else
                            SizedBox(
                              width: double.infinity,
                              height: 42,
                              child: FilledButton.icon(
                                onPressed: () {
                                  StudioHaptics.tick(enabled: haptics);
                                  unawaited(
                                    ref
                                        .read(packsVmProvider.notifier)
                                        .downloadPack(pack.id),
                                  );
                                },
                                icon: const Icon(
                                  Icons.download_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  'Download ${pack.id} (+VAD)',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Matte-black hardware oscilloscope.
                OscilloscopeView(
                  level: dictation.audioLevel,
                  isRecording: dictation.isListening,
                  height: 142,
                  topRightLabel: '16 kHz',
                  bottomLeftLabel: dictation.lastSessionDurationMs != null
                      ? '${(dictation.lastSessionDurationMs! / 1000).toStringAsFixed(2)}s'
                      : '0.00s',
                  bottomRightLabel: 'BEAM ${settings.engine.beamWidth}',
                ),
                const SizedBox(height: 18),

                // Centered tactile shutter button.
                Center(
                  child: StudioShutterButton(
                    isRecording: dictation.isListening,
                    size: 80,
                    onTap: () => ref
                        .read(dictationVmProvider.notifier)
                        .toggle(injectIntoTarget: true),
                  ),
                ),
                const SizedBox(height: 18),

                // 2x2 interactive visual quick-control grid.
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.15,
                  children: [
                    _QuickTile(
                      icon: Icons.picture_in_picture_alt_rounded,
                      label: 'Floating Mic',
                      value: overlay.isActive ? 'ON' : 'OFF',
                      active: overlay.isActive,
                      onTap: () {
                        StudioHaptics.tick(enabled: haptics);
                        if (supportsOverlay) {
                          unawaited(
                            ref
                                .read(overlayVmProvider.notifier)
                                .setEnabled(!overlay.isActive),
                          );
                        } else {
                          ref
                              .read(overlayVmProvider.notifier)
                              .setSimulatorVisible(!overlay.isActive);
                        }
                      },
                    ),
                    _QuickTile(
                      icon: Icons.keyboard_rounded,
                      label: 'Keyboard',
                      value: perms.ime ? 'SWITCH' : 'ENABLE',
                      active: perms.ime,
                      onTap: () async {
                        StudioHaptics.tick(enabled: haptics);
                        if (!supportsOverlay) {
                          ref
                              .read(appStageVmProvider.notifier)
                              .openPermissions();
                          return;
                        }
                        if (perms.ime) {
                          await ref
                              .read(permissionsVmProvider.notifier)
                              .openImePicker();
                        } else {
                          await ref
                              .read(permissionsVmProvider.notifier)
                              .request(PermissionKey.ime);
                        }
                      },
                    ),
                    _QuickTile(
                      icon: Icons.abc_rounded,
                      label: 'Hinglish',
                      value: settings.engine.hinglishTransliterate ? 'a–z' : 'OFF',
                      active: settings.engine.hinglishTransliterate,
                      onTap: () {
                        StudioHaptics.tick(enabled: haptics);
                        ref
                            .read(settingsVmProvider.notifier)
                            .setHinglishTransliterate(
                              !settings.engine.hinglishTransliterate,
                            );
                      },
                    ),
                    _QuickTile(
                      icon: Icons.speed_rounded,
                      label: 'Beam',
                      value: settings.engine.beamWidth == 4 ? '4 · ACC' : '1 · FAST',
                      active: settings.engine.beamWidth == 4,
                      onTap: () {
                        StudioHaptics.tick(enabled: haptics);
                        ref.read(settingsVmProvider.notifier).setBeamWidth(
                              settings.engine.beamWidth == 4 ? 1 : 4,
                            );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Transcript card with compact icon actions.
                StudioGroupLabel(
                  text: 'Transcript',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (dictation.lastEouEvent != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            'EOU ${(dictation.lastEouEvent!.probability * 100).round()}%',
                            style: StudioTheme.monoStyle.copyWith(
                              color: s.sage,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Copy',
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        onPressed: dictation.committedText.isEmpty
                            ? null
                            : () async {
                                StudioHaptics.tick(enabled: haptics);
                                await Clipboard.setData(
                                  ClipboardData(text: dictation.committedText),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Copied')),
                                );
                              },
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Clear',
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        onPressed: dictation.committedWords.isEmpty &&
                                dictation.partialWords.isEmpty
                            ? null
                            : () {
                                StudioHaptics.tick(enabled: haptics);
                                ref
                                    .read(dictationVmProvider.notifier)
                                    .clearTranscript();
                              },
                      ),
                    ],
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 62),
                          child: dictation.committedText.isEmpty &&
                                  dictation.partialText.isEmpty
                              ? Text(
                                  lang.samplePhrase,
                                  textDirection: lang.isRtl
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: s.muted),
                                )
                              : Directionality(
                                  textDirection: lang.isRtl
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                  child: RichText(
                                    text: TextSpan(
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w500,
                                          ),
                                      children: [
                                        TextSpan(text: dictation.committedText),
                                        if (dictation.partialText.isNotEmpty)
                                          TextSpan(
                                            text: dictation.partialText,
                                            style: TextStyle(color: s.vermilion),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                        if (dictation.committedWords.isNotEmpty) ...[
                          const Divider(height: 18),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final w in dictation.committedWords
                                  .where((w) => w.text.trim().isNotEmpty)
                                  .take(16))
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    '${_formatTimestamp(w.start)} ${w.text}',
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _contextController,
                  onChanged: (v) => ref
                      .read(settingsVmProvider.notifier)
                      .setContextBiasing(v),
                  style: StudioTheme.monoStyle.copyWith(fontSize: 12.5),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.auto_fix_high_rounded, size: 18),
                    hintText: 'Bias words: VoiceType, Mumbai, TinyASR...',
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

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: active ? s.ink : s.hairline,
          width: active ? 1.2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: active ? s.vermilion : s.muted,
                  ),
                  const Spacer(),
                  TallyDot(
                    color: active ? s.sage : s.hairline,
                    size: 7,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                value,
                style: StudioTheme.monoStyle.copyWith(
                  color: s.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
