import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/tinyasr_catalog.dart';
import '../models/app_state.dart';
import '../widgets/waveform_visualizer.dart';

class TestLabScreen extends StatefulWidget {
  const TestLabScreen({
    super.key,
    required this.controller,
    required this.onOpenLanguages,
  });

  final AppController controller;
  final VoidCallback onOpenLanguages;

  @override
  State<TestLabScreen> createState() => _TestLabScreenState();
}

class _TestLabScreenState extends State<TestLabScreen> {
  final TextEditingController _mockFieldController = TextEditingController();
  final TextEditingController _contextController = TextEditingController();
  String _lastSyncedInjection = '';

  @override
  void dispose() {
    _mockFieldController.dispose();
    _contextController.dispose();
    super.dispose();
  }

  void _syncInjectedText(String value) {
    if (value != _lastSyncedInjection) {
      _lastSyncedInjection = value;
      _mockFieldController.text = value;
      _mockFieldController.selection = TextSelection.fromPosition(
        TextPosition(offset: value.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final lang = c.activeLanguage;
    final pack = c.activePack;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    _syncInjectedText(c.lastInjectedPreview);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Runtime status pill
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _StatusBadge(
                      icon: Icons.offline_pin_rounded,
                      label: c.runtime.runtimeLabel,
                      color: c.runtime.isNativeLoaded
                          ? scheme.primary
                          : scheme.tertiary,
                    ),
                    _StatusBadge(
                      icon: Icons.memory_rounded,
                      label:
                          '${pack.sizeMiB.toStringAsFixed(1)} MiB · ${pack.id}',
                      color: scheme.secondary,
                    ),
                    if (c.autoDetectLanguage)
                      _StatusBadge(
                        icon: Icons.auto_awesome_rounded,
                        label: c.lastDetectedLanguage != null
                            ? 'tinylid: ${c.lastDetectedLanguage} (${((c.lastDetectedConfidence ?? 0) * 100).round()}%)'
                            : 'tinylid auto-detect ON',
                        color: const Color(0xFF7C3AED),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Active language selector card
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: ListTile(
                    onTap: widget.onOpenLanguages,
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

                // Hero Voice Dictation Studio Card
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(
                      color: c.isListening
                          ? const Color(0xFFE11D48).withValues(alpha: 0.55)
                          : scheme.outlineVariant,
                      width: c.isListening ? 1.5 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              c.isListening
                                  ? 'Streaming 2-Pass Decode...'
                                  : 'Voice Test Studio',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            if (c.lastEouEvent != null)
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
                                  'EOU ${(c.lastEouEvent!.probability * 100).round()}%',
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
                          level: c.audioLevel,
                          isActive: c.isListening,
                          barCount: 28,
                          height: 48,
                          color: c.isListening
                              ? const Color(0xFFE11D48)
                              : scheme.primary,
                        ),
                        const SizedBox(height: 16),
                        // Big pulsing mic button
                        GestureDetector(
                          onTap: () => c.toggleDictation(injectIntoPreview: true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: c.isListening ? 92 : 84,
                            height: c.isListening ? 92 : 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: c.isListening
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
                                  color: (c.isListening
                                          ? const Color(0xFFE11D48)
                                          : scheme.primary)
                                      .withValues(alpha: 0.35),
                                  blurRadius: c.isListening ? 28 : 16,
                                  spreadRadius: c.isListening ? 4 : 0,
                                ),
                              ],
                            ),
                            child: Icon(
                              c.isListening
                                  ? Icons.stop_rounded
                                  : Icons.mic_rounded,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          c.isListening
                              ? 'Tap to stop (beam=${c.beamWidth})'
                              : 'Tap to speak & test ${lang.name}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Sample phrase preview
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
                                'Sample phrase (${lang.code}):',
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

                // Transcript card (commit + partial + word timestamps)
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
                            if (c.lastSessionDurationMs != null)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Text(
                                  '${(c.lastSessionDurationMs! / 1000).toStringAsFixed(2)}s',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Copy transcript',
                              onPressed: c.committedText.isEmpty
                                  ? null
                                  : () {
                                      Clipboard.setData(
                                        ClipboardData(text: c.committedText),
                                      );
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
                              onPressed: c.committedWords.isEmpty &&
                                      c.partialWords.isEmpty
                                  ? null
                                  : c.clearTranscript,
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
                          child: c.committedText.isEmpty && c.partialText.isEmpty
                              ? Text(
                                  'Tap the mic button above or launch the floating Extension Flow Button to watch streaming partial & committed text appear here with punctuation and timestamps.',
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
                                        TextSpan(text: c.committedText),
                                        if (c.partialText.isNotEmpty)
                                          TextSpan(
                                            text:
                                                ' ${c.partialText}',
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
                        if (c.committedWords.isNotEmpty) ...[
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
                              for (final w in c.committedWords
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

                // Target app input box for testing the floating bubble injection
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
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Floating Extension Button Target Box',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Switch(
                              value: c.showInAppBubbleSimulator,
                              onChanged: c.setInAppBubbleSimulator,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Toggle the floating bubble on, drag it to either screen edge, tap it, and watch it type right into this box.',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _mockFieldController,
                          maxLines: 3,
                          textDirection: lang.isRtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          decoration: InputDecoration(
                            hintText:
                                'Transcribed text from the floating button types here...',
                            filled: true,
                            fillColor: scheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _mockFieldController.clear();
                                c.clearInjectedPreview();
                              },
                              icon: const Icon(Icons.clear_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _contextController,
                          onChanged: c.setContextBiasing,
                          decoration: InputDecoration(
                            labelText:
                                'Context Biasing (tinyasr_session_set_context)',
                            hintText: 'e.g. VoiceType, TinyASR, Kubernetes, Karachi',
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
                              selected: c.autoDetectLanguage,
                              onSelected: c.setAutoDetectLanguage,
                              label: const Text('Auto-detect (tinylid)'),
                            ),
                            FilterChip(
                              selected: c.useTinyPar,
                              onSelected: c.setUseTinyPar,
                              label: const Text('Paragraphs (tinypar)'),
                            ),
                            FilterChip(
                              selected: c.beamWidth == 4,
                              onSelected: (v) => c.setBeamWidth(v ? 4 : 1),
                              label: Text('Beam ${c.beamWidth}'),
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
