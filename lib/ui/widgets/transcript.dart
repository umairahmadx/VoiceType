import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import 'studio_layout.dart';
import 'voice_controls.dart';

String formatDuration(int milliseconds, {bool precise = false}) {
  final ms = math.max(0, milliseconds);
  final minutes = (ms ~/ 60000).toString().padLeft(2, '0');
  final seconds = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds${precise ? '.${ms ~/ 100 % 10}' : ''}';
}

class Transcript extends ConsumerStatefulWidget {
  const Transcript({required this.lang, super.key});
  final SupportedLanguage lang;
  @override
  ConsumerState<Transcript> createState() => _TranscriptState();
}

class _TranscriptState extends ConsumerState<Transcript> {
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _copy(String words) async {
    feedbackTick(ref);
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: words));
      message = 'Transcript copied';
    } on Object {
      message = 'Could not copy. Select the text to copy it manually.';
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _clear() async {
    final ok = await confirmAction(
      context,
      title: 'Clear transcript?',
      body: 'The current text and word timings will be removed.',
      action: 'Clear',
    );
    if (ok && mounted && !ref.read(dictationVmProvider).isListening) {
      feedbackTick(ref);
      ref.read(dictationVmProvider.notifier).clearTranscript();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final (text, partial, live, count, recordedCode) = ref.watch(
      dictationVmProvider.select(
        (d) => (
          d.committedText,
          d.partialText,
          d.isListening,
          d.committedWords.length,
          d.transcriptLanguageCode,
        ),
      ),
    );
    ref.listen(
      dictationVmProvider.select((d) => (d.committedText, d.partialText)),
      (previous, next) {
        // Read older lines without the next partial pulling the page back down.
        if (!_scroll.hasClients || _scroll.position.extentAfter > 48) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scroll.hasClients) {
            _scroll.jumpTo(_scroll.position.maxScrollExtent);
          }
        });
      },
    );
    final empty = text.isEmpty && partial.isEmpty;
    final compact =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.sizeOf(context).width < 340;
    final rtl = !empty && recordedCode != null
        ? TinyAsrCatalog.languageByCode(recordedCode).isRtl
        : widget.lang.isRtl;
    final direction = rtl ? TextDirection.rtl : TextDirection.ltr;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 7, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Transcript',
                      style: TextStyle(
                        color: s.muted,
                        letterSpacing: -.15,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (!empty) ...[
                  IconButton(
                    tooltip: 'Copy transcript',
                    onPressed: text.isEmpty ? null : () => _copy(text),
                    icon: const Icon(Icons.copy_rounded, size: 20),
                  ),
                  if (!live)
                    IconButton(
                      tooltip: 'Clear transcript',
                      onPressed: _clear,
                      icon: const Icon(Icons.delete_outline_rounded, size: 22),
                    ),
                ] else
                  const SizedBox(height: 48),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(0, 6, 9, 10),
                child: empty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            live
                                ? 'Speak now…'
                                : 'Your words will appear here.',
                            style: TextStyle(
                              color: s.muted,
                              fontSize: 20,
                              letterSpacing: -.4,
                              height: 1.45,
                            ),
                          ),
                          if (!live) ...[
                            const SizedBox(height: 24),
                            Text(
                              'Try saying',
                              style: TextStyle(color: s.muted, fontSize: 14),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: rtl
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Text(
                                widget.lang.samplePhrase,
                                textDirection: direction,
                                style: TextStyle(
                                  fontSize: 17,
                                  color: s.ink,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ],
                      )
                    : SelectionArea(
                        child: Text.rich(
                          TextSpan(
                            text: text,
                            children: [
                              if (partial.isNotEmpty)
                                TextSpan(
                                  text: partial,
                                  style: TextStyle(color: s.vermilion),
                                ),
                            ],
                          ),
                          textDirection: direction,
                          style: TextStyle(
                            color: s.ink,
                            fontWeight: FontWeight.w400,
                            letterSpacing: -.3,
                            fontSize: 21,
                            height: 1.48,
                          ),
                        ),
                      ),
              ),
            ),
            if (count > 0) ...[
              const Divider(endIndent: 8),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _showTimings(context),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 50),
                        child: Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 18,
                              color: s.muted,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                'Word timings',
                                style: TextStyle(
                                  color: s.muted,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: s.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!compact)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        '$count ${count == 1 ? 'word' : 'words'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showTimings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (context) => FractionallySizedBox(
        heightFactor: .73,
        child: SafeArea(
          top: false,
          child: Consumer(
            builder: (context, ref, child) {
              final d = ref.watch(dictationVmProvider);
              final s = context.studio;
              final eou = d.lastEouEvent;
              final words = d.committedWords
                  .where((w) => w.text.trim().isNotEmpty)
                  .toList();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Word timings',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    Text(
                      'Start time · Original speech${eou == null ? '' : ' · End of turn ${(eou.probability * 100).round()}%'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.separated(
                        itemCount: words.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Text(
                                formatDuration(
                                  (words[i].start * 1000).round(),
                                  precise: true,
                                ),
                                style: TextStyle(
                                  color: s.vermilion,
                                  fontSize: 14,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Text(
                                  words[i].text.trim(),
                                  style: const TextStyle(fontSize: 17),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
