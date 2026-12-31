import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/providers.dart';
import '../widgets/studio_components.dart';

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
    final s = context.studio;
    final packsState = ref.watch(packsVmProvider);
    final packsNotifier = ref.read(packsVmProvider.notifier);
    final diskBacked =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;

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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Compact tabular summary bar.
                StudioPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${TinyAsrCatalog.allLanguages.length} LANGUAGES · ${TinyAsrCatalog.packs.length} PACKS · ${packsNotifier.totalInstalledMiB.toStringAsFixed(1)} MB',
                          style: StudioTheme.monoStyle.copyWith(
                            color: s.muted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TallyDot(
                        color: packsState.installedPackIds.isNotEmpty
                            ? s.sage
                            : s.muted,
                        size: 6,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${packsState.installedPackIds.length} READY',
                        style: StudioTheme.monoStyle.copyWith(
                          color: s.ink,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Hairline search bar.
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(color: s.ink, fontSize: 14),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search Hindi, Urdu, Arabic, ja, uz-Cyrl...',
                    hintStyle: TextStyle(color: s.muted, fontSize: 13.5),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: s.muted,
                    ),
                    filled: true,
                    fillColor: s.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: s.hairline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: s.hairline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: s.ink),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Minimal horizontal pill filter bar.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'INSTALLED',
                        selected: _onlyInstalled,
                        onTap: () =>
                            setState(() => _onlyInstalled = !_onlyInstalled),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'RTL',
                        selected: _onlyRtl,
                        onTap: () => setState(() => _onlyRtl = !_onlyRtl),
                      ),
                      const SizedBox(width: 6),
                      for (final region in LanguageRegion.values) ...[
                        _FilterPill(
                          label: region.label.toUpperCase(),
                          selected: _region == region,
                          onTap: () => setState(() => _region = region),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (filteredPacks.isEmpty)
                  StudioPanel(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No packs match your filter.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  )
                else
                  for (final pack in filteredPacks) ...[
                    _PackModuleCard(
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
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? s.ink : s.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? s.ink : s.hairline),
        ),
        child: Text(
          label,
          style: StudioTheme.monoStyle.copyWith(
            color: selected ? s.surface : s.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

class _PackModuleCard extends StatelessWidget {
  const _PackModuleCard({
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
    final s = context.studio;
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

    return StudioPanel(
      borderColor: installed ? s.sage.withValues(alpha: 0.35) : s.hairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                TallyDot(
                  color: installed ? s.sage : s.hairline,
                  size: 7,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pack.fileName,
                        style: StudioTheme.monoStyle.copyWith(
                          color: s.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${pack.sizeMiB.toStringAsFixed(1)} MB · ${pack.languages.length} ${pack.languages.length == 1 ? 'entry' : 'entries'}',
                        style: StudioTheme.monoStyle.copyWith(
                          color: s.muted,
                          fontSize: 10.5,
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
                        width: 64,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4,
                            color: s.vermilion,
                            backgroundColor: s.surfaceSubtle,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cancel download',
                        visualDensity: VisualDensity.compact,
                        onPressed: onCancel,
                        icon: Icon(Icons.close_rounded, size: 17, color: s.muted),
                      ),
                    ],
                  )
                else if (installed)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'OFFLINE',
                        style: StudioTheme.monoStyle.copyWith(
                          color: s.sage,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (allowRemove)
                        IconButton(
                          tooltip: 'Remove pack',
                          visualDensity: VisualDensity.compact,
                          onPressed: onRemove,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: s.muted,
                          ),
                        ),
                    ],
                  )
                else
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: s.ink,
                      side: BorderSide(color: s.hairline),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    onPressed: onDownload,
                    child: Text(
                      'DOWNLOAD',
                      style: StudioTheme.monoStyle.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Text(
                error,
                style: TextStyle(color: s.vermilion, fontSize: 12),
              ),
            ),
          Divider(height: 1, color: s.hairline),
          for (var i = 0; i < visibleLanguages.length; i++) ...[
            _LanguageRow(
              lang: visibleLanguages[i],
              isActive:
                  packsState.activeLanguageCode == visibleLanguages[i].code,
              onTap: () => onSelectLanguage(visibleLanguages[i].code),
            ),
            if (i < visibleLanguages.length - 1)
              Divider(height: 1, indent: 14, endIndent: 14, color: s.hairline),
          ],
        ],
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
    final s = context.studio;
    final b = lang.benchmark;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                lang.code.length > 5
                    ? lang.code.substring(0, 2).toUpperCase()
                    : lang.code.toUpperCase(),
                style: StudioTheme.monoStyle.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isActive ? s.vermilion : s.muted,
                ),
              ),
            ),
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
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isActive ? s.ink : s.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        lang.nativeName,
                        textDirection:
                            lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: s.muted,
                        ),
                      ),
                      if (lang.isRtl) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: s.surfaceSubtle,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: s.hairline),
                          ),
                          child: Text(
                            'RTL',
                            style: StudioTheme.monoStyle.copyWith(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: s.muted,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (b.fleursWer != null || b.cv17Wer != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        b.fleursWer != null
                            ? 'WER ${b.fleursWer}%${b.mlKitFleursWer != null ? '  ·  ML KIT ${b.mlKitFleursWer}%' : ''}'
                            : 'CV17 ${b.cv17Wer}%',
                        style: StudioTheme.monoStyle.copyWith(
                          color: s.muted,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (isActive)
              TallyDot(color: s.vermilion, size: 7)
            else
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: s.hairline,
              ),
          ],
        ),
      ),
    );
  }
}
