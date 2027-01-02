import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/language_pack.dart';
import '../../domain/tinyasr_catalog.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/packs_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import '../widgets/oscilloscope_view.dart';
import '../widgets/studio_layout.dart';
import '../widgets/transcript.dart';
import '../widgets/voice_controls.dart';

class TestLabView extends ConsumerWidget {
  const TestLabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(packsVmProvider.select((p) => p.activeLanguageCode));
    final lang = TinyAsrCatalog.languageByCode(code);
    final ready = ref.watch(
      packsVmProvider.select((p) => p.isInstalled(lang.packId)),
    );
    final synced = ref.watch(packsVmProvider.select((p) => p.diskSynced));
    final listening = ref.watch(
      dictationVmProvider.select((d) => d.isListening),
    );
    final error = ref.watch(dictationVmProvider.select((d) => d.errorMessage));
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return StudioPage(
      width: 570,
      child: LayoutBuilder(
        builder: (context, box) {
          final small = box.maxHeight < 620 || scale > 1.2;
          final scroll =
              box.maxHeight < 465 ||
              scale > 1.5 ||
              (scale > 1.2 && box.maxHeight < 550);
          final status = listening || ready;
          final controls = _MicControls(enabled: status, small: small);
          final content = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: !synced && !ready
                ? const Center(child: CircularProgressIndicator())
                : !status
                ? _GetPack(lang)
                : error != null
                ? _ErrorPanel(error)
                : Transcript(lang: lang),
          );
          final main = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageTitle('VoiceType', brand: true, trailing: _Privacy()),
              _LanguageRow(lang),
              SizedBox(height: small ? 10 : 18),
              if (scroll)
                SizedBox(height: 270, child: content)
              else
                Expanded(child: content),
              if (status) ...[
                SizedBox(height: small ? 9 : 22),
                SizedBox(
                  height: small ? 40 : 72,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28),
                    child: LevelHistory(),
                  ),
                ),
                SizedBox(height: small ? 5 : 12),
                const _Clock(),
              ],
              SizedBox(height: small ? 8 : 15),
            ],
          );
          return Column(
            children: [
              Expanded(
                child: scroll ? SingleChildScrollView(child: main) : main,
              ),
              controls,
            ],
          );
        },
      ),
    );
  }
}

class _Privacy extends ConsumerWidget {
  const _Privacy();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      permissionsVmProvider.select((p) => p.grantedCount),
    );
    final native = ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final s = context.studio;
    return Tooltip(
      message: 'Permissions ($count/4)',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openOutsideRecorder(
          ref,
          'permissions',
          ref.read(appStageVmProvider.notifier).openPermissions,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                native
                    ? Icons.verified_user_outlined
                    : Icons.visibility_outlined,
                size: 17,
                color: native ? s.sage : s.muted,
              ),
              if (MediaQuery.textScalerOf(context).scale(16) <= 20 &&
                  MediaQuery.sizeOf(context).width >= 345) ...[
                const SizedBox(width: 6),
                Text(
                  native ? 'On device' : 'Preview',
                  style: TextStyle(
                    color: s.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageRow extends ConsumerWidget {
  const _LanguageRow(this.lang);
  final SupportedLanguage lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.studio;
    final roman = ref.watch(
      settingsVmProvider.select((v) => v.engine.hinglishTransliterate),
    );
    final isHindi = lang.code == 'hi';
    final listening = ref.watch(
      dictationVmProvider.select((d) => d.isListening),
    );
    final narrow =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.sizeOf(context).width < 345;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Flexible(
            child: Material(
              color: s.surface,
              borderRadius: BorderRadius.circular(25),
              child: InkWell(
                borderRadius: BorderRadius.circular(25),
                onTap: () {
                  feedbackTick(ref);
                  ref.read(selectedTabVmProvider.notifier).select(1);
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(15, 5, 12, 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.translate_rounded, size: 19, color: s.ink),
                        const SizedBox(width: 9),
                        Flexible(
                          child: Text(
                            lang.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Icon(
                          Icons.expand_more_rounded,
                          size: 20,
                          color: s.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (isHindi) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Semantics(
                toggled: roman,
                enabled: !listening,
                child: Tooltip(
                  message: listening
                      ? 'Stop recording to change script'
                      : 'Write Hindi in Latin letters',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: listening
                        ? null
                        : () {
                            feedbackTick(ref);
                            ref
                                .read(settingsVmProvider.notifier)
                                .setHinglishTransliterate(!roman);
                          },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: narrow ? 9 : 14,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!narrow) ...[
                              Icon(
                                roman
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked,
                                color: roman ? s.vermilion : s.muted,
                                size: 18,
                              ),
                              const SizedBox(width: 7),
                            ],
                            Flexible(
                              child: Text(
                                'Hinglish',
                                style: TextStyle(
                                  color: roman ? s.vermilion : s.muted,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ] else if (lang.name != lang.nativeName && !narrow) ...[
            const SizedBox(width: 14),
            Flexible(
              child: Text(
                lang.nativeName,
                textDirection: lang.isRtl
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: TextStyle(color: s.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Clock extends ConsumerStatefulWidget {
  const _Clock();
  @override
  ConsumerState<_Clock> createState() => _ClockState();
}

class _ClockState extends ConsumerState<_Clock> {
  Timer? _timer;
  DateTime? _start;

  void _listen(bool active) {
    _timer?.cancel();
    _timer = null;
    _start = active ? DateTime.now() : null;
    if (active) {
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _listen(ref.read(dictationVmProvider).isListening);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final live = ref.watch(dictationVmProvider.select((d) => d.isListening));
    final last = ref.watch(
      dictationVmProvider.select((d) => d.lastSessionDurationMs),
    );
    ref.listen(
      dictationVmProvider.select((d) => d.isListening),
      (_, v) => _listen(v),
    );
    final time = _start == null
        ? (last ?? 0)
        : DateTime.now().difference(_start!).inMilliseconds;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 9,
      children: [
        if (live) Icon(Icons.circle, color: s.vermilion, size: 8),
        Text(
          live
              ? 'Listening'
              : last == null
              ? 'Tap to dictate'
              : 'Finished',
          style: TextStyle(
            color: live ? s.ink : s.muted,
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
        ),
        if (last != null || live)
          Text(
            formatDuration(time),
            style: TextStyle(
              color: s.muted,
              fontSize: 15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}

class _MicControls extends ConsumerWidget {
  const _MicControls({required this.enabled, required this.small});
  final bool enabled;
  final bool small;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.studio;
    final listening = ref.watch(
      dictationVmProvider.select((d) => d.isListening),
    );
    final size = small ? 74.0 : 94.0;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final gap = ((MediaQuery.sizeOf(context).width - size - 108) / 4).clamp(
      8.0,
      45.0,
    );
    Widget sideButton(String label, IconData icon, VoidCallback onTap) =>
        IconButton(
          tooltip: label,
          icon: Icon(icon, size: 24),
          style: IconButton.styleFrom(
            backgroundColor: s.surface,
            foregroundColor: s.ink,
            fixedSize: const Size.square(52),
          ),
          onPressed: onTap,
        );
    return Padding(
      padding: EdgeInsets.only(bottom: small ? 10 : 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          sideButton(
            'Keyboard',
            Icons.keyboard_outlined,
            () => switchKeyboard(ref),
          ),
          SizedBox(width: gap),
          Semantics(
            button: true,
            enabled: enabled,
            label: listening ? 'Stop recording' : 'Start recording',
            child: Container(
              height: size,
              width: size,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: enabled ? s.vermilion.withValues(alpha: .10) : s.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: enabled
                      ? s.vermilion.withValues(alpha: .32)
                      : s.hairline,
                ),
              ),
              child: Material(
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                color: enabled
                    ? (dark ? const Color(0xFFFF7054) : s.vermilion)
                    : s.surfaceSubtle,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: enabled
                      ? () => ref
                            .read(dictationVmProvider.notifier)
                            .toggle(injectIntoTarget: true)
                      : null,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 160),
                      child: listening
                          ? Container(
                              width: 25,
                              height: 25,
                              decoration: BoxDecoration(
                                color: dark ? s.canvas : Colors.white,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            )
                          : Icon(
                              Icons.mic_rounded,
                              size: size * .43,
                              color: enabled
                                  ? (dark ? s.canvas : Colors.white)
                                  : s.muted,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: gap),
          sideButton(
            'Quick controls',
            Icons.tune_rounded,
            () => showStudioSheet<void>(
              context,
              'Quick controls',
              const VoiceTools(quick: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends ConsumerWidget {
  const _ErrorPanel(this.error);
  final String error;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: SingleChildScrollView(
      child: Column(
        children: [
          Icon(
            Icons.mic_off_outlined,
            color: context.studio.vermilion,
            size: 36,
          ),
          const SizedBox(height: 12),
          Text(error, textAlign: TextAlign.center),
          TextButton(
            onPressed: ref.read(dictationVmProvider.notifier).clearError,
            child: const Text('Dismiss'),
          ),
        ],
      ),
    ),
  );
}

class _GetPack extends ConsumerWidget {
  const _GetPack(this.language);
  final SupportedLanguage language;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(packsVmProvider);
    final model = ref.read(packsVmProvider.notifier);
    final pack = TinyAsrCatalog.packById(language.packId);
    final progress = state.downloadProgress[pack.id];
    final error = state.downloadErrors[pack.id];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.download_for_offline_outlined,
              color: context.studio.vermilion,
              size: 42,
            ),
            const SizedBox(height: 16),
            Text(
              'Set up ${language.name}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Download this pack once to dictate offline. Includes ${pack.languages.map((l) => l.name).join(', ')}.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.studio.muted),
            ),
            if (error != null)
              Text(error, style: TextStyle(color: context.studio.vermilion)),
            const SizedBox(height: 20),
            if (progress == null)
              FilledButton.icon(
                icon: const Icon(Icons.download_rounded, size: 20),
                label: Text('Download · ${pack.sizeMiB.toStringAsFixed(1)} MB'),
                onPressed: () => model.downloadPack(pack.id),
              )
            else ...[
              LinearProgressIndicator(
                value: progress,
                color: context.studio.vermilion,
              ),
              TextButton(
                onPressed: () => model.cancelDownload(pack.id),
                child: Text('Cancel · ${(progress * 100).round()}%'),
              ),
            ],
            TextButton(
              onPressed: () =>
                  ref.read(selectedTabVmProvider.notifier).select(1),
              child: const Text('Choose another language'),
            ),
          ],
        ),
      ),
    );
  }
}
