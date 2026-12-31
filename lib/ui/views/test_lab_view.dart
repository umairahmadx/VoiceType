import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/tinyasr_catalog.dart';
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
  late final TextEditingController _mockFieldController;
  late final TextEditingController _contextController;

  @override
  void initState() {
    super.initState();
    _mockFieldController = TextEditingController(
      text: ref.read(dictationVmProvider).injectedPreviewText,
    );
    _contextController = TextEditingController(
      text: ref.read(settingsVmProvider).engine.contextBiasing,
    );
  }

  @override
  void dispose() {
    _mockFieldController.dispose();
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
    ref.listen<String>(
      dictationVmProvider.select((s) => s.injectedPreviewText),
      (prev, next) {
        if (_mockFieldController.text != next) {
          _mockFieldController.value = TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          );
        }
      },
    );

    final s = context.studio;
    final dictation = ref.watch(dictationVmProvider);
    final packs = ref.watch(packsVmProvider);
    final settings = ref.watch(settingsVmProvider);
    final overlay = ref.watch(overlayVmProvider);
    final nativeStatus = ref.watch(nativeEngineStatusProvider);
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;

    final lang = TinyAsrCatalog.languageByCode(packs.activeLanguageCode);
    final pack = TinyAsrCatalog.packById(lang.packId);
    final packInstalled = packs.isInstalled(pack.id);
    final packProgress = packs.downloadProgress[pack.id];
    final packError = packs.downloadErrors[pack.id];

    final engineLabel = !supportsOverlay
        ? 'ANDROID APK FOR LIVE MIC'
        : nativeStatus.loaded
            ? 'TINYASR V${nativeStatus.version} · READY'
            : (nativeStatus.error?.toUpperCase() ?? 'CHECKING ENGINE');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Compact engine status + active language switcher bar.
                Row(
                  children: [
                    TallyDot(
                      color: nativeStatus.loaded ? s.sage : s.muted,
                      size: 6,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        engineLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StudioTheme.monoStyle.copyWith(
                          color: s.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          ref.read(selectedTabVmProvider.notifier).select(1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: s.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: s.hairline),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              lang.code.split('-').first.toUpperCase(),
                              style: StudioTheme.monoStyle.copyWith(
                                color: s.vermilion,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              lang.name,
                              style: TextStyle(
                                color: s.ink,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.unfold_more_rounded,
                              size: 14,
                              color: s.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (dictation.errorMessage != null) ...[
                  StudioPanel(
                    color: s.vermilionSoft,
                    borderColor: s.vermilion.withValues(alpha: 0.35),
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                    child: Row(
                      children: [
                        TallyDot(color: s.vermilion, size: 7),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            dictation.errorMessage!,
                            style: TextStyle(
                              color: s.ink,
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => ref
                              .read(dictationVmProvider.notifier)
                              .clearError(),
                          icon: Icon(Icons.close_rounded, size: 16, color: s.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                if (!packInstalled) ...[
                  StudioPanel(
                    padding: const EdgeInsets.all(14),
                    borderColor: s.vermilion.withValues(alpha: 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            TallyDot(color: s.vermilion, size: 7),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${pack.fileName} required',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              '${pack.sizeMiB.toStringAsFixed(1)} MB',
                              style: StudioTheme.monoStyle.copyWith(
                                color: s.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Download this pack + Silero VAD (1.8 MB) from Hugging Face to dictate offline.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (packError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            packError,
                            style: TextStyle(color: s.vermilion, fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (packProgress != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: packProgress,
                              minHeight: 4,
                              color: s.vermilion,
                              backgroundColor: s.surfaceSubtle,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                'EXTRACTING ${(packProgress * 100).round()}%',
                                style: StudioTheme.monoStyle.copyWith(
                                  color: s.muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => ref
                                    .read(packsVmProvider.notifier)
                                    .cancelDownload(pack.id),
                                child: Text(
                                  'CANCEL',
                                  style: StudioTheme.monoStyle.copyWith(
                                    color: s.vermilion,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else
                          SizedBox(
                            height: 42,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: s.ink,
                                foregroundColor: s.surface,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => unawaited(
                                ref
                                    .read(packsVmProvider.notifier)
                                    .downloadPack(pack.id),
                              ),
                              child: Text(
                                'DOWNLOAD ${pack.id.toUpperCase()}',
                                style: StudioTheme.monoStyle.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Signature dark hardware oscilloscope viewport.
                OscilloscopeView(
                  level: dictation.audioLevel,
                  isRecording: dictation.isListening,
                  topRightLabel: '16 kHz · MONO',
                  bottomLeftLabel: dictation.lastSessionDurationMs != null
                      ? '${(dictation.lastSessionDurationMs! / 1000).toStringAsFixed(2)}s'
                      : '0.00s',
                  bottomRightLabel: dictation.isListening
                      ? 'BEAM ${settings.engine.beamWidth} · LIVE'
                      : 'BEAM ${settings.engine.beamWidth} · IDLE',
                ),
                const SizedBox(height: 22),

                // Iconic tactile circular shutter button.
                Center(
                  child: Column(
                    children: [
                      StudioShutterButton(
                        isRecording: dictation.isListening,
                        size: 78,
                        onTap: () => ref
                            .read(dictationVmProvider.notifier)
                            .toggle(injectIntoTarget: true),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        dictation.isListening
                            ? 'SPEAK NOW · TAP TO STOP'
                            : 'VOICE TEST STUDIO',
                        style: StudioTheme.monoStyle.copyWith(
                          color: dictation.isListening ? s.vermilion : s.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Transcript tape panel.
                StudioGroupLabel(
                  text: 'Transcript Tape',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (dictation.lastEouEvent != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Text(
                            'EOU ${(dictation.lastEouEvent!.probability * 100).round()}%',
                            style: StudioTheme.monoStyle.copyWith(
                              color: s.sage,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      GestureDetector(
                        onTap: dictation.committedText.isEmpty
                            ? null
                            : () async {
                                await Clipboard.setData(
                                  ClipboardData(text: dictation.committedText),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Transcript copied'),
                                  ),
                                );
                              },
                        child: Text(
                          'COPY',
                          style: StudioTheme.monoStyle.copyWith(
                            color: dictation.committedText.isEmpty
                                ? s.hairline
                                : s.ink,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: dictation.committedWords.isEmpty &&
                                dictation.partialWords.isEmpty
                            ? null
                            : () => ref
                                .read(dictationVmProvider.notifier)
                                .clearTranscript(),
                        child: Text(
                          'CLEAR',
                          style: StudioTheme.monoStyle.copyWith(
                            color: dictation.committedWords.isEmpty &&
                                    dictation.partialWords.isEmpty
                                ? s.hairline
                                : s.vermilion,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                StudioPanel(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 74),
                        child: dictation.committedText.isEmpty &&
                                dictation.partialText.isEmpty
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Spoken words stream here live with punctuation and timestamps.',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: s.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Try saying: “${lang.samplePhrase}”',
                                      textDirection: lang.isRtl
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: s.ink),
                                    ),
                                  ),
                                ],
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
                                          height: 1.5,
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
                        const SizedBox(height: 14),
                        Divider(height: 1, color: s.hairline),
                        const SizedBox(height: 10),
                        for (final w in dictation.committedWords
                            .where((w) => w.text.trim().isNotEmpty)
                            .take(18))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Text(
                                  '[${_formatTimestamp(w.start)}]',
                                  style: StudioTheme.monoStyle.copyWith(
                                    color: s.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    w.text,
                                    style: StudioTheme.monoStyle.copyWith(
                                      color: s.ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // System controls panel.
                const StudioGroupLabel(text: 'System Controls'),
                StudioPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        dense: true,
                        title: Text(
                          supportsOverlay
                              ? 'Floating Mic Over Apps'
                              : 'Floating Button Preview',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          supportsOverlay
                              ? 'Single system button visible above other apps'
                              : 'Web/Desktop draggable preview puck',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        value: supportsOverlay
                            ? overlay.mode == OverlayMode.systemOverlay
                            : overlay.mode == OverlayMode.simulator,
                        onChanged: overlay.isTransitioning
                            ? null
                            : (v) {
                                if (supportsOverlay) {
                                  unawaited(
                                    ref
                                        .read(overlayVmProvider.notifier)
                                        .setEnabled(v),
                                  );
                                } else {
                                  ref
                                      .read(overlayVmProvider.notifier)
                                      .setSimulatorVisible(v);
                                }
                              },
                      ),
                      if (supportsOverlay) ...[
                        Divider(height: 1, color: s.hairline),
                        ListTile(
                          dense: true,
                          title: Text(
                            'Switch to VoiceType Keyboard',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          subtitle: Text(
                            'Direct typing inside WhatsApp, Notes, Chrome',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_rounded,
                            size: 17,
                            color: s.muted,
                          ),
                          onTap: () => unawaited(
                            ref
                                .read(permissionsVmProvider.notifier)
                                .openImePicker(),
                          ),
                        ),
                      ],
                      Divider(height: 1, color: s.hairline),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'CONTEXT BIASING',
                              style: StudioTheme.monoStyle.copyWith(
                                color: s.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _contextController,
                              onChanged: (v) => ref
                                  .read(settingsVmProvider.notifier)
                                  .setContextBiasing(v),
                              style: StudioTheme.monoStyle.copyWith(
                                fontSize: 12.5,
                                color: s.ink,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'VoiceType, TinyASR, Karachi...',
                                filled: true,
                                fillColor: s.surfaceSubtle,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: s.hairline),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: s.hairline),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(color: s.ink),
                                ),
                              ),
                            ),
                            if (!supportsOverlay) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _mockFieldController,
                                maxLines: 2,
                                onChanged: (value) => ref
                                    .read(dictationVmProvider.notifier)
                                    .setInjectedPreviewManually(value),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'Target text box (preview)...',
                                  filled: true,
                                  fillColor: s.surfaceSubtle,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: s.hairline),
                                  ),
                                ),
                              ),
                            ],
                          ],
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
