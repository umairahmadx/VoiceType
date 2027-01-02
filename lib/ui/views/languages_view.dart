import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/providers.dart';
import '../widgets/studio_layout.dart';
import '../widgets/voice_controls.dart';

typedef _Filters = ({LanguageRegion region, bool rtl, bool installed});
const _defaults = (region: LanguageRegion.all, rtl: false, installed: false);

class LanguagesView extends ConsumerStatefulWidget {
  const LanguagesView({super.key});
  @override
  ConsumerState<LanguagesView> createState() => _LanguagesViewState();
}

class _LanguagesViewState extends ConsumerState<LanguagesView> {
  final _query = TextEditingController();
  final _list = ScrollController();
  _Filters _filters = _defaults;

  @override
  void dispose() {
    _query.dispose();
    _list.dispose();
    super.dispose();
  }

  void _refresh() {
    if (_list.hasClients) _list.jumpTo(0);
    setState(() {});
  }

  Future<void> _showFilters() async {
    FocusManager.instance.primaryFocus?.unfocus();
    var draft = _filters;
    final selection = await showStudioSheet<_Filters>(
      context,
      'Filter languages',
      StatefulBuilder(
        builder: (context, update) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OptionRow(
                Icons.offline_pin_outlined,
                'Installed only',
                value: draft.installed,
                onToggle: (v) => update(
                  () => draft = (
                    region: draft.region,
                    rtl: draft.rtl,
                    installed: v,
                  ),
                ),
              ),
              OptionRow(
                Icons.format_textdirection_r_to_l_rounded,
                'Right-to-left scripts',
                value: draft.rtl,
                onToggle: (v) => update(
                  () => draft = (
                    region: draft.region,
                    rtl: v,
                    installed: draft.installed,
                  ),
                ),
              ),
              const SectionHeading('Region'),
              for (final region in LanguageRegion.values)
                ListTile(
                  title: Text(region.label),
                  selected: draft.region == region,
                  selectedColor: context.studio.vermilion,
                  trailing: draft.region == region
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => update(
                    () => draft = (
                      region: region,
                      rtl: draft.rtl,
                      installed: draft.installed,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(context, draft),
                child: const Text('Apply filters'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, _defaults),
                child: const Text('Reset filters'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || selection == null) return;
    _filters = selection;
    _refresh();
  }

  Future<void> _select(SupportedLanguage language) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final current = ref.read(packsVmProvider).activeLanguageCode;
    if (current != language.code && ref.read(dictationVmProvider).isListening) {
      final ok = await confirmAction(
        context,
        title: 'Switch to ${language.name}?',
        body: 'Switching languages will stop the current recording.',
        action: 'Stop and switch',
      );
      if (!mounted || !ok) return;
    }
    feedbackTick(ref);
    ref.read(packsVmProvider.notifier).selectLanguage(language.code);
    ref.read(selectedTabVmProvider.notifier).select(0);
    _query.clear();
    _filters = _defaults;
    _refresh();
  }

  void _storage() {
    FocusManager.instance.primaryFocus?.unfocus();
    showStudioSheet<void>(context, 'On-device storage', const _Storage());
  }

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final packs = ref.watch(packsVmProvider);
    final query = _query.text.toLowerCase().trim();
    final total = ref.read(packsVmProvider.notifier).totalInstalledMiB;
    final installed = <SupportedLanguage>[];
    final available = <(LanguagePack, List<SupportedLanguage>)>[];
    for (final pack in TinyAsrCatalog.packs) {
      final ready = packs.isInstalled(pack.id);
      if (_filters.installed && !ready) continue;
      final visible = pack.languages.where((lang) {
        if (_filters.rtl && !lang.isRtl) return false;
        if (_filters.region != LanguageRegion.all &&
            lang.region != _filters.region) {
          return false;
        }
        return query.isEmpty ||
            lang.name.toLowerCase().contains(query) ||
            lang.nativeName.toLowerCase().contains(query) ||
            lang.code.toLowerCase().contains(query) ||
            pack.id.toLowerCase().contains(query);
      }).toList();
      if (visible.isEmpty) continue;
      if (ready) {
        installed.addAll(visible);
      } else {
        available.add((pack, visible));
      }
    }
    final active = packs.activeLanguageCode;
    installed.sort((a, b) {
      if (a.code == b.code) return 0;
      if (a.code == active) return -1;
      if (b.code == active) return 1;
      return a.name.compareTo(b.name);
    });
    final filtered = _filters != _defaults;
    final narrow =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.sizeOf(context).width < 350;
    final hits = [
      if (installed.isNotEmpty) ...[
        SectionHeading(
          'Installed (${installed.length})',
          action: TextButton(
            onPressed: _storage,
            child: Text(
              'Manage',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: s.vermilion,
              ),
            ),
          ),
        ),
        for (final lang in installed)
          _LanguageRow(
            key: ValueKey(lang.code),
            language: lang,
            active: active == lang.code,
            onSelect: () => _select(lang),
          ),
      ],
      if (available.isNotEmpty) ...[
        const SectionHeading('Available to download'),
        for (final (pack, languages) in available)
          _DownloadRow(
            key: ValueKey(pack.id),
            pack: pack,
            visible: languages,
            state: packs,
          ),
      ],
      if (available.isEmpty && installed.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
          child: Column(
            children: [
              Icon(Icons.search_off_rounded, size: 36, color: s.muted),
              const SizedBox(height: 14),
              Text(
                'No matches',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Try a different name or region.',
                style: TextStyle(color: s.muted),
              ),
              TextButton(
                onPressed: () {
                  _query.clear();
                  _filters = _defaults;
                  _refresh();
                },
                child: const Text('Show all languages'),
              ),
            ],
          ),
        ),
    ];
    return StudioPage(
      child: Column(
        children: [
          if (MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom >
              400)
            PageTitle(
              'Languages',
              trailing: Tooltip(
                message: 'Manage storage',
                child: TextButton(
                  onPressed: _storage,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.storage_rounded, color: s.muted, size: 19),
                      if (!narrow) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${total.round()} MB',
                          style: TextStyle(fontSize: 14, color: s.muted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _query,
                    onChanged: (_) => _refresh(),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: narrow
                          ? 'Search'
                          : 'Search ${TinyAsrCatalog.allLanguages.length} languages',
                      prefixIcon: Icon(Icons.search_rounded, color: s.muted),
                      suffixIcon: _query.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded, size: 19),
                              onPressed: () {
                                _query.clear();
                                _refresh();
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Filter languages',
                  icon: const Icon(Icons.tune_rounded, size: 22),
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    fixedSize: const Size.square(52),
                    backgroundColor: filtered ? s.vermilionSoft : s.surface,
                    foregroundColor: filtered ? s.vermilion : s.ink,
                  ),
                  onPressed: _showFilters,
                ),
              ],
            ),
          ),
          if (filtered)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      [
                        if (_filters.installed) 'Installed',
                        if (_filters.rtl) 'RTL',
                        if (_filters.region != LanguageRegion.all)
                          _filters.region.label,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Clear filters',
                    onPressed: () {
                      _filters = _defaults;
                      _refresh();
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _list,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              itemCount: hits.length,
              itemBuilder: (_, i) => hits[i],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.active,
    required this.onSelect,
    super.key,
  });
  final SupportedLanguage language;
  final bool active;
  final VoidCallback onSelect;
  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final name = language.nativeName;
    final showNative = name != language.name;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? s.vermilionSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: onSelect,
          borderRadius: BorderRadius.circular(17),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _Glyph(language, active: active),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        language.name,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.3,
                          color: active ? s.vermilion : s.ink,
                        ),
                      ),
                      if (showNative) ...[
                        const SizedBox(height: 2),
                        Text(
                          name,
                          textDirection: language.isRtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          style: TextStyle(
                            color: s.muted,
                            height: 1.35,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (active)
                  Icon(Icons.check_circle_rounded, color: s.vermilion, size: 24)
                else if (language.isRtl)
                  Text('RTL', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Glyph extends StatelessWidget {
  const _Glyph(this.lang, {this.active = false});
  final SupportedLanguage lang;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final symbol = switch (lang.code) {
      'hi' => 'अ',
      'ur' => 'ا',
      'mr' => 'म',
      'te' => 'త',
      'ar' => 'ع',
      'hi-Latn' => 'Hi',
      'te-Latn' => 'Te',
      'zh-Hans' || 'zh-Hant' => '文',
      'ru' => 'Я',
      'uk' => 'Ї',
      'en' => 'A',
      _ => lang.code.split('-').first.toUpperCase(),
    };
    return ExcludeSemantics(
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: active ? s.vermilion : s.surface,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            symbol,
            style: TextStyle(
              fontFamilyFallback: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.fontFamilyFallback,
              fontSize: symbol.length == 1 ? 20 : 14.5,
              height: 1.2,
              letterSpacing: -.35,
              fontWeight: FontWeight.w700,
              color: active ? s.canvas : s.muted,
            ),
          ),
        ),
      ),
    );
  }
}

String _names(List<SupportedLanguage> languages) =>
    languages.map((l) => l.name).join(', ');

class _DownloadRow extends ConsumerWidget {
  const _DownloadRow({
    required this.pack,
    required this.visible,
    required this.state,
    super.key,
  });
  final LanguagePack pack;
  final List<SupportedLanguage> visible;
  final PacksState state;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.studio;
    final vm = ref.read(packsVmProvider.notifier);
    final progress = state.downloadProgress[pack.id];
    final failed = state.downloadErrors[pack.id] != null;
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 12),
      minVerticalPadding: 10,
      horizontalTitleGap: 14,
      leading: _Glyph(visible.first),
      title: Text(
        _names(visible),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      subtitle: Text(
        progress != null
            ? 'Downloading · ${(progress * 100).round()}%'
            : failed
            ? 'Download failed · Tap for details'
            : '${pack.sizeMiB.toStringAsFixed(1)} MB${pack.languages.length > 1 ? ' · ${pack.languages.length} languages' : ''}',
        style: TextStyle(fontSize: 13.5, color: failed ? s.vermilion : s.muted),
      ),
      trailing: progress != null
          ? IconButton(
              tooltip: 'Cancel download',
              onPressed: () => vm.cancelDownload(pack.id),
              icon: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 29,
                    child: CircularProgressIndicator(
                      value: progress,
                      color: s.vermilion,
                      strokeWidth: 2.5,
                    ),
                  ),
                  const Icon(Icons.close_rounded, size: 17),
                ],
              ),
            )
          : IconButton(
              tooltip: 'Download ${_names(pack.languages)}',
              icon: Icon(
                failed ? Icons.refresh_rounded : Icons.download_rounded,
                color: s.vermilion,
              ),
              onPressed: () {
                feedbackTick(ref);
                unawaited(vm.downloadPack(pack.id));
              },
            ),
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        _showPack(context, pack);
      },
    );
  }
}

class _Storage extends ConsumerWidget {
  const _Storage();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packs = ref.watch(packsVmProvider);
    final total = ref.read(packsVmProvider.notifier).totalInstalledMiB.round();
    final installed = TinyAsrCatalog.packs.where(
      (p) => packs.isInstalled(p.id),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          installed.isEmpty
              ? 'No packs installed yet.'
              : '$total MB including shared voice detection. Tap a pack to see details or remove it.',
          style: TextStyle(color: context.studio.muted),
        ),
        const SizedBox(height: 12),
        for (final pack in installed)
          ListTile(
            title: Text(_names(pack.languages)),
            subtitle: Text('${pack.sizeMiB.toStringAsFixed(1)} MB'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showPack(context, pack),
          ),
      ],
    );
  }
}

void _showPack(BuildContext context, LanguagePack pack) {
  showStudioSheet<void>(
    context,
    'Language pack',
    Consumer(
      builder: (context, ref, child) {
        final s = context.studio;
        final packs = ref.watch(packsVmProvider);
        final vm = ref.read(packsVmProvider.notifier);
        final installed = packs.isInstalled(pack.id);
        final removable =
            ref.watch(overlayRepositoryProvider).supportsSystemOverlay ||
            !pack.isPreloaded;
        final progress = packs.downloadProgress[pack.id];
        final error = packs.downloadErrors[pack.id];
        final inUse =
            ref.watch(dictationVmProvider.select((d) => d.isListening)) &&
            pack.languages.any((l) => l.code == packs.activeLanguageCode);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${pack.sizeMiB.toStringAsFixed(1)} MB · ${pack.fileName}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            for (final language in pack.languages) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  language.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: Text(
                  language.nativeName,
                  textDirection: language.isRtl
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                ),
                trailing: language.isRtl ? const Text('RTL') : null,
              ),
              if (language.benchmark.fleursWer case final wer?)
                Text(
                  'FLEURS word error rate · $wer%',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else if (language.benchmark.cv17Wer case final wer?)
                Text(
                  'CV17 word error rate · $wer%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: 10),
            ],
            if (error != null)
              Text(error, style: TextStyle(color: s.vermilion)),
            const SizedBox(height: 12),
            if (progress != null) ...[
              LinearProgressIndicator(value: progress, color: s.vermilion),
              TextButton(
                onPressed: () => vm.cancelDownload(pack.id),
                child: Text('Cancel download · ${(progress * 100).round()}%'),
              ),
            ] else if (!installed)
              FilledButton(
                onPressed: () => vm.downloadPack(pack.id),
                child: const Text('Download pack'),
              )
            else if (inUse)
              const Text('Stop recording before removing this pack.')
            else if (removable)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline_rounded),
                style: TextButton.styleFrom(foregroundColor: s.vermilion),
                label: const Text('Remove pack'),
                onPressed: () async {
                  final ok = await confirmAction(
                    context,
                    title: 'Remove this pack?',
                    body:
                        '${_names(pack.languages)} will need to be downloaded again before use.',
                    action: 'Remove',
                  );
                  if (!ok || !context.mounted) return;
                  vm.removePack(pack.id);
                  Navigator.pop(context);
                },
              )
            else
              const Text('Included in this preview.'),
          ],
        );
      },
    ),
  );
}
