import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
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
    final haptics = ref.watch(settingsVmProvider.select((v) => v.hapticsEnabled));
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Compact 3-tile visual stat strip.
                Row(
                  children: [
                    _StatTile(
                      label: 'LANGS',
                      value: '${TinyAsrCatalog.allLanguages.length}',
                    ),
                    const SizedBox(width: 8),
                    _StatTile(
                      label: 'READY',
                      value: '${packsState.installedPackIds.length}',
                      dotColor: packsState.installedPackIds.isNotEmpty
                          ? s.sage
                          : null,
                    ),
                    const SizedBox(width: 8),
                    _StatTile(
                      label: 'DISK',
                      value:
                          '${packsNotifier.totalInstalledMiB.toStringAsFixed(0)} MB',
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                    hintText: 'Hinglish, Hindi, Urdu, Arabic, ja...',
                  ),
                ),
                const SizedBox(height: 10),

                // Predefined M3 FilterChip + ChoiceChip strip.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('INSTALLED'),
                        selected: _onlyInstalled,
                        onSelected: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          setState(() => _onlyInstalled = v);
                        },
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        label: const Text('RTL'),
                        selected: _onlyRtl,
                        onSelected: (v) {
                          StudioHaptics.tick(enabled: haptics);
                          setState(() => _onlyRtl = v);
                        },
                      ),
                      const SizedBox(width: 6),
                      for (final region in LanguageRegion.values) ...[
                        ChoiceChip(
                          label: Text(region.label.toUpperCase()),
                          selected: _region == region,
                          onSelected: (_) {
                            StudioHaptics.tick(enabled: haptics);
                            setState(() => _region = region);
                          },
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                if (filteredPacks.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Column(
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 28,
                            color: s.muted,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No matching packs',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final pack in filteredPacks) ...[
                    _PackCard(
                      pack: pack,
                      packsState: packsState,
                      allowRemove: diskBacked || !pack.isPreloaded,
                      haptics: haptics,
                      query: _query,
                      region: _region,
                      onlyRtl: _onlyRtl,
                      onDownload: () =>
                          unawaited(packsNotifier.downloadPack(pack.id)),
                      onCancel: () => packsNotifier.cancelDownload(pack.id),
                      onRemove: () => packsNotifier.removePack(pack.id),
                      onSelectLanguage: (code) {
                        StudioHaptics.tick(enabled: haptics);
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

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    this.dotColor,
  });

  final String label;
  final String value;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    label,
                    style: StudioTheme.monoStyle.copyWith(
                      color: s.muted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (dotColor != null) ...[
                    const Spacer(),
                    TallyDot(color: dotColor!, size: 6),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: StudioTheme.monoStyle.copyWith(
                  color: s.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackCard extends StatelessWidget {
  const _PackCard({
    required this.pack,
    required this.packsState,
    required this.allowRemove,
    required this.haptics,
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
  final bool haptics;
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
    final isHinglishPack = pack.id == 'vani-en-hi-te-roman';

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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: installed
              ? s.sage.withValues(alpha: 0.4)
              : isHinglishPack
                  ? s.vermilion.withValues(alpha: 0.45)
                  : s.hairline,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            dense: true,
            leading: TallyDot(
              color: installed
                  ? s.sage
                  : isHinglishPack
                      ? s.vermilion
                      : s.hairline,
              size: 8,
            ),
            title: Text(
              isHinglishPack ? 'Hinglish / Tenglish (Native)' : pack.id,
              style: StudioTheme.monoStyle.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              '${pack.sizeMiB.toStringAsFixed(1)} MB · ${isHinglishPack ? 'a–z + EN' : pack.fileName}',
              style: StudioTheme.monoStyle.copyWith(fontSize: 10, color: s.muted),
            ),
            trailing: progress != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 2.5,
                          color: s.vermilion,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Cancel',
                        icon: const Icon(Icons.close_rounded, size: 17),
                        onPressed: () {
                          StudioHaptics.tick(enabled: haptics);
                          onCancel();
                        },
                      ),
                    ],
                  )
                : installed
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.offline_pin_rounded,
                              size: 18, color: s.sage),
                          if (allowRemove)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Remove',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              onPressed: () {
                                StudioHaptics.tick(enabled: haptics);
                                onRemove();
                              },
                            ),
                        ],
                      )
                    : IconButton.filledTonal(
                        tooltip: 'Download',
                        icon: const Icon(Icons.download_rounded, size: 18),
                        onPressed: () {
                          StudioHaptics.tick(enabled: haptics);
                          onDownload();
                        },
                      ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  error,
                  style: TextStyle(color: s.vermilion, fontSize: 11.5),
                ),
              ),
            ),
          const Divider(height: 1),
          for (var i = 0; i < visibleLanguages.length; i++) ...[
            _LanguageTile(
              lang: visibleLanguages[i],
              isActive:
                  packsState.activeLanguageCode == visibleLanguages[i].code,
              onTap: () => onSelectLanguage(visibleLanguages[i].code),
            ),
            if (i < visibleLanguages.length - 1)
              const Divider(height: 1, indent: 16, endIndent: 16),
          ],
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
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
    return ListTile(
      dense: true,
      onTap: onTap,
      leading: SizedBox(
        width: 42,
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
      title: Row(
        children: [
          Flexible(
            child: Text(
              lang.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            lang.nativeName,
            textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(fontSize: 12, color: s.muted),
          ),
          if (lang.isRtl) ...[
            const SizedBox(width: 6),
            const Chip(
              label: Text('RTL'),
              visualDensity: VisualDensity(horizontal: -4, vertical: -4),
              padding: EdgeInsets.symmetric(horizontal: 4),
            ),
          ],
        ],
      ),
      subtitle: (b.fleursWer != null || b.cv17Wer != null)
          ? Text(
              b.fleursWer != null
                  ? 'WER ${b.fleursWer}%'
                  : 'CV17 ${b.cv17Wer}%',
              style: StudioTheme.monoStyle.copyWith(fontSize: 10, color: s.muted),
            )
          : null,
      trailing: isActive
          ? TallyDot(color: s.vermilion, size: 7)
          : Icon(Icons.chevron_right_rounded, size: 17, color: s.hairline),
    );
  }
}
