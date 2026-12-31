import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/providers.dart';

class LanguagesView extends ConsumerStatefulWidget {
  const LanguagesView({super.key});

  @override
  ConsumerState<LanguagesView> createState() => _LanguagesViewState();
}

class _LanguagesViewState extends ConsumerState<LanguagesView> {
  String _query = '';
  LanguageRegion _region = LanguageRegion.all;
  bool _onlyInstalled = false;
  bool _onlyRtl = false;

  @override
  Widget build(BuildContext context) {
    final packsState = ref.watch(packsVmProvider);
    final packsNotifier = ref.read(packsVmProvider.notifier);
    final diskBacked =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final filteredPacks = TinyAsrCatalog.packs.where((pack) {
      if (_onlyInstalled && !packsState.isInstalled(pack.id)) return false;
      final q = _query.trim().toLowerCase();
      return pack.languages.any((lang) {
        if (_onlyRtl && !lang.isRtl) return false;
        if (_region != LanguageRegion.all && lang.region != _region) {
          return false;
        }
        if (q.isEmpty) return true;
        return lang.name.toLowerCase().contains(q) ||
            lang.nativeName.toLowerCase().contains(q) ||
            lang.code.toLowerCase().contains(q) ||
            pack.id.toLowerCase().contains(q);
      });
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 0,
                  color: scheme.primaryContainer.withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: scheme.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${TinyAsrCatalog.allLanguages.length} Languages & Script Variants · ${TinyAsrCatalog.packs.length} Packs',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pack sizes: ${TinyAsrCatalog.minPackSizeMiB.toStringAsFixed(1)}–${TinyAsrCatalog.maxPackSizeMiB.toStringAsFixed(1)} MiB · Disk: ${packsNotifier.totalInstalledMiB.toStringAsFixed(1)} MiB (+ silero_vad & tinypar auto)',
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Chip(
                          avatar: Icon(
                            Icons.offline_bolt_rounded,
                            size: 16,
                            color: scheme.primary,
                          ),
                          label: Text(
                            '${packsState.installedPackIds.length} ready offline',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search Hindi, Urdu, Arabic, ja, uz-Cyrl...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: scheme.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        selected: _onlyInstalled,
                        onSelected: (v) => setState(() => _onlyInstalled = v),
                        label: const Text('Installed'),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        selected: _onlyRtl,
                        onSelected: (v) => setState(() => _onlyRtl = v),
                        label: const Text('RTL'),
                      ),
                      const SizedBox(width: 8),
                      for (final region in LanguageRegion.values) ...[
                        ChoiceChip(
                          selected: _region == region,
                          onSelected: (_) => setState(() => _region = region),
                          label: Text(region.label),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (filteredPacks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No language packs match your filter.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  for (final pack in filteredPacks) ...[
                    _PackCard(
                      pack: pack,
                      packsState: packsState,
                      allowRemove: diskBacked || !pack.isPreloaded,
                      query: _query,
                      region: _region,
                      onlyRtl: _onlyRtl,
                      onDownload: () =>
                          unawaited(packsNotifier.downloadPack(pack.id)),
                      onCancel: () => packsNotifier.cancelDownload(pack.id),
                      onRemove: () => packsNotifier.removePack(pack.id),
                      onSelectLanguage: (code) {
                        packsNotifier.selectLanguage(code);
                        ref.read(selectedTabVmProvider.notifier).select(0);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PackCard extends StatelessWidget {
  const _PackCard({
    required this.pack,
    required this.packsState,
    required this.allowRemove,
    required this.query,
    required this.region,
    required this.onlyRtl,
    required this.onDownload,
    required this.onCancel,
    required this.onRemove,
    required this.onSelectLanguage,
  });

  final LanguagePack pack;
  final PacksState packsState;
  final bool allowRemove;
  final String query;
  final LanguageRegion region;
  final bool onlyRtl;
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onRemove;
  final ValueChanged<String> onSelectLanguage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final installed = packsState.isInstalled(pack.id);
    final progress = packsState.downloadProgress[pack.id];
    final error = packsState.downloadErrors[pack.id];

    final visibleLanguages = pack.languages.where((lang) {
      if (onlyRtl && !lang.isRtl) return false;
      if (region != LanguageRegion.all && lang.region != region) return false;
      final q = query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return lang.name.toLowerCase().contains(q) ||
          lang.nativeName.toLowerCase().contains(q) ||
          lang.code.toLowerCase().contains(q) ||
          pack.id.toLowerCase().contains(q);
    }).toList();

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: installed
              ? scheme.primary.withValues(alpha: 0.4)
              : scheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  installed
                      ? Icons.cloud_done_rounded
                      : Icons.archive_outlined,
                  size: 18,
                  color: installed ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pack.fileName,
                        style: textTheme.labelLarge?.copyWith(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${pack.sizeMiB.toStringAsFixed(1)} MiB gzipped · ${pack.languages.length} ${pack.languages.length == 1 ? 'language' : 'languages/variants'}',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (progress != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 72,
                        child: LinearProgressIndicator(value: progress),
                      ),
                      IconButton(
                        tooltip: 'Cancel download',
                        visualDensity: VisualDensity.compact,
                        onPressed: onCancel,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  )
                else if (installed)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: const Text('Offline'),
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: scheme.primary,
                        ),
                      ),
                      if (allowRemove)
                        IconButton(
                          tooltip: 'Remove pack',
                          visualDensity: VisualDensity.compact,
                          onPressed: onRemove,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                        ),
                    ],
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: onDownload,
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: Text('${pack.sizeMiB.toStringAsFixed(0)} MiB'),
                  ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 6),
              Text(
                error,
                style: textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const Divider(height: 18),
            for (final lang in visibleLanguages)
              _LanguageRow(
                lang: lang,
                isActive: packsState.activeLanguageCode == lang.code,
                onTap: () => onSelectLanguage(lang.code),
              ),
          ],
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.lang,
    required this.isActive,
    required this.onTap,
  });

  final SupportedLanguage lang;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final b = lang.benchmark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive
                    ? scheme.primary
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                lang.code.length > 5
                    ? lang.code.substring(0, 2).toUpperCase()
                    : lang.code.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: isActive ? scheme.onPrimary : scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          lang.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isActive ? scheme.primary : scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        lang.nativeName,
                        textDirection:
                            lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      if (lang.isRtl) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'RTL',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (b.fleursWer != null || b.cv17Wer != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (b.fleursWer != null)
                            _MetricPill(
                              label: 'TinyASR ${b.fleursWer}%',
                              highlight: true,
                            ),
                          if (b.mlKitFleursWer != null)
                            _MetricPill(label: 'ML Kit ${b.mlKitFleursWer}%'),
                          if (b.appleSpeechFleursWer != null)
                            _MetricPill(
                              label: 'Apple ${b.appleSpeechFleursWer}%',
                            ),
                          if (b.fleursWer == null && b.cv17Wer != null)
                            _MetricPill(
                              label: 'CV17 ${b.cv17Wer}%',
                              highlight: true,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              isActive ? Icons.radio_button_checked : Icons.play_arrow_rounded,
              color: isActive ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: highlight
            ? scheme.primaryContainer.withValues(alpha: 0.7)
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
          color: highlight ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
