import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/tinyasr_catalog.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import '../widgets/waveform_visualizer.dart';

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

  @override
  Widget build(BuildContext context) {
    // Sync TextEditingController ONLY inside ref.listen — NEVER inside build().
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

    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final runtimeBadgeLabel = !supportsOverlay
        ? 'Android APK required for live mic'
        : nativeStatus.loaded
            ? 'TinyASR Native v${nativeStatus.version} (Offline)'
            : (nativeStatus.error ?? 'Checking native engine...');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (dictation.errorMessage != null) ...[
                  MaterialBanner(
                    content: Text(dictation.errorMessage!),
                    leading: Icon(Icons.error_outline, color: scheme.error),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            ref.read(dictationVmProvider.notifier).clearError(),
                        child: const Text('Dismiss'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _StatusBadge(
                      icon: nativeStatus.loaded
                          ? Icons.verified_rounded
                          : Icons.offline_pin_rounded,
                      label: runtimeBadgeLabel,
                      color: nativeStatus.loaded
                          ? scheme.primary
                          : scheme.tertiary,
                    ),
                    _StatusBadge(
                      icon: packInstalled
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_download_outlined,
                      label:
                          '${pack.sizeMiB.toStringAsFixed(1)} MiB · ${pack.id}',
                      color: packInstalled ? scheme.secondary : scheme.error,
                    ),
                    if (settings.engine.autoDetectLanguage)
                      _StatusBadge(
                        icon: Icons.auto_awesome_rounded,
                        label: dictation.detectedLanguageCode != null
                            ? 'tinylid: ${dictation.detectedLanguageCode} (${((dictation.detectedConfidence ?? 0) * 100).round()}%)'
                            : 'tinylid auto-detect ON',
                        color: const Color(0xFF7C3AED),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!packInstalled) ...[
                  Card(
                    elevation: 0,
                    color: scheme.errorContainer.withValues(alpha: 0.45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: scheme.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.download_for_offline_rounded,
                                  color: scheme.error),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${pack.fileName} not downloaded yet',
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Download the real offline TinyASR model (~${pack.sizeMiB.toStringAsFixed(0)} MiB) + Silero VAD (~1.8 MiB) from Hugging Face before dictating.',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (packError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              packError,
                              style: textTheme.bodySmall
                                  ?.copyWith(color: scheme.error),
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (packProgress != null) ...[
                            LinearProgressIndicator(value: packProgress),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Downloading & extracting... ${(packProgress * 100).round()}%',
                                  style: textTheme.labelSmall,
                                ),
                                TextButton(
                                  onPressed: () => ref
                                      .read(packsVmProvider.notifier)
                                      .cancelDownload(pack.id),
                                  child: const Text('Cancel'),
                                ),
                              ],
                            ),
                          ] else
                            FilledButton.icon(
                              onPressed: () => unawaited(
                                ref
                                    .read(packsVmProvider.notifier)
                                    .downloadPack(pack.id),
                              ),
                              icon: const Icon(Icons.download_rounded),
                              label: Text(
                                'Download ${pack.id} (${pack.sizeMiB.toStringAsFixed(1)} MiB)',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: ListTile(
                    onTap: () => ref.read(selectedTabVmProvider.notifier).select(1),
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Text(
                        lang.code.split('-').first.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    title: Text(
                      '${lang.name} (${lang.nativeName})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      lang.benchmark.fleursWer != null
                          ? 'FLEURS WER: ${lang.benchmark.fleursWer}% · Tap to switch across ${TinyAsrCatalog.allLanguages.length} languages'
                          : 'Tap to browse all ${TinyAsrCatalog.allLanguages.length} languages & variants',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(
                      color: dictation.isListening
                          ? const Color(0xFFE11D48).withValues(alpha: 0.55)
                          : scheme.outlineVariant,
                      width: dictation.isListening ? 1.5 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              dictation.isListening
                                  ? 'Listening (Live 2-Pass)...'
                                  : 'Voice Test Studio',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            if (dictation.lastEouEvent != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'EOU ${(dictation.lastEouEvent!.probability * 100).round()}%',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        WaveformVisualizer(
                          level: dictation.audioLevel,
                          isActive: dictation.isListening,
                          barCount: 28,
                          height: 48,
                          color: dictation.isListening
                              ? const Color(0xFFE11D48)
                              : scheme.primary,
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () => ref
                              .read(dictationVmProvider.notifier)
                              .toggle(injectIntoTarget: true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: dictation.isListening ? 92 : 84,
                            height: dictation.isListening ? 92 : 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: dictation.isListening
                                    ? [
                                        const Color(0xFFE11D48),
                                        const Color(0xFFBE123C),
                                      ]
                                    : [scheme.primary, const Color(0xFF0F766E)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (dictation.isListening
                                          ? const Color(0xFFE11D48)
                                          : scheme.primary)
                                      .withValues(alpha: 0.35),
                                  blurRadius: dictation.isListening ? 28 : 16,
                                  spreadRadius: dictation.isListening ? 4 : 0,
                                ),
                              ],
                            ),
                            child: Icon(
                              dictation.isListening
                                  ? Icons.stop_rounded
                                  : Icons.mic_rounded,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          dictation.isListening
                              ? 'Speak now — tap to stop (beam=${settings.engine.beamWidth})'
                              : packInstalled
                                  ? 'Tap to speak in ${lang.name}'
                                  : 'Download ${pack.id} pack above to start',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Try saying in ${lang.name} (${lang.code}):',
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                lang.samplePhrase,
                                textDirection: lang.isRtl
                                    ? TextDirection.rtl
                                    : TextDirection.ltr,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Transcript Output',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            if (dictation.lastSessionDurationMs != null)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Text(
                                  '${(dictation.lastSessionDurationMs! / 1000).toStringAsFixed(2)}s',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Copy transcript',
                              onPressed: dictation.committedText.isEmpty
                                  ? null
                                  : () async {
                                      await Clipboard.setData(
                                        ClipboardData(
                                          text: dictation.committedText,
                                        ),
                                      );
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('Transcript copied!'),
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.copy_rounded, size: 18),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Clear transcript',
                              onPressed: dictation.committedWords.isEmpty &&
                                      dictation.partialWords.isEmpty
                                  ? null
                                  : () => ref
                                      .read(dictationVmProvider.notifier)
                                      .clearTranscript(),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          constraints: const BoxConstraints(minHeight: 92),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: dictation.committedText.isEmpty &&
                                  dictation.partialText.isEmpty
                              ? Text(
                                  'Your real spoken words appear here live as TinyASR decodes 16 kHz microphone audio on-device.',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                )
                              : Directionality(
                                  textDirection: lang.isRtl
                                      ? TextDirection.rtl
                                      : TextDirection.ltr,
                                  child: RichText(
                                    text: TextSpan(
                                      style: textTheme.bodyLarge?.copyWith(
                                        height: 1.5,
                                        color: scheme.onSurface,
                                      ),
                                      children: [
                                        TextSpan(text: dictation.committedText),
                                        if (dictation.partialText.isNotEmpty)
                                          TextSpan(
                                            text: dictation.partialText,
                                            style: TextStyle(
                                              color: scheme.primary,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                        if (dictation.committedWords.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Word Timestamps (TinyASR JSON)',
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final w in dictation.committedWords
                                  .where((w) => w.text.trim().isNotEmpty))
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${w.text}  ${w.start.toStringAsFixed(1)}s',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.picture_in_picture_alt_rounded,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                supportsOverlay
                                    ? 'Floating Mic Over Other Apps'
                                    : 'Floating Extension Button Preview',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Switch(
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
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          supportsOverlay
                              ? 'Single system-wide Android overlay that stays visible when you switch to WhatsApp, Chrome, or Notes.'
                              : 'Toggle the draggable bubble preview on Web/Desktop.',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (supportsOverlay) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => unawaited(
                              ref
                                  .read(permissionsVmProvider.notifier)
                                  .openImePicker(),
                            ),
                            icon: const Icon(Icons.keyboard_alt_outlined),
                            label: const Text('Switch Keyboard to VoiceType'),
                          ),
                        ],
                        if (!supportsOverlay) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _mockFieldController,
                            maxLines: 3,
                            textDirection: lang.isRtl
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            onChanged: (value) => ref
                                .read(dictationVmProvider.notifier)
                                .setInjectedPreviewManually(value),
                            decoration: InputDecoration(
                              hintText: 'Preview transcript text appears here...',
                              filled: true,
                              fillColor: scheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              suffixIcon: IconButton(
                                onPressed: () => ref
                                    .read(dictationVmProvider.notifier)
                                    .clearInjectedPreview(),
                                icon: const Icon(Icons.clear_rounded),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _contextController,
                          onChanged: (v) => ref
                              .read(settingsVmProvider.notifier)
                              .setContextBiasing(v),
                          decoration: InputDecoration(
                            labelText:
                                'Context Biasing (tinyasr_session_set_context)',
                            hintText:
                                'e.g. VoiceType, TinyASR, Kubernetes, Karachi',
                            prefixIcon: const Icon(Icons.tune_rounded),
                            filled: true,
                            fillColor: scheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            FilterChip(
                              selected: settings.engine.useTinyPar,
                              onSelected: (v) => ref
                                  .read(settingsVmProvider.notifier)
                                  .setUseTinyPar(v),
                              label: const Text('Paragraphs (tinypar)'),
                            ),
                            FilterChip(
                              selected: settings.engine.beamWidth == 4,
                              onSelected: (v) => ref
                                  .read(settingsVmProvider.notifier)
                                  .setBeamWidth(v ? 4 : 1),
                              label: Text('Beam ${settings.engine.beamWidth}'),
                            ),
                          ],
                        ),
                      ],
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
