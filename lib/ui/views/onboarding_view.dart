import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/settings_vm.dart';
import '../widgets/studio_components.dart';

/// Two clean visual slides — zero permission jargon, jumps straight into
/// VoiceType Studio so permissions are requested contextually (just-in-time).
class OnboardingView extends ConsumerStatefulWidget {
  const OnboardingView({super.key});

  @override
  ConsumerState<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends ConsumerState<OnboardingView> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const _slides = [
    _SlideData(
      index: '01',
      assetPath: 'assets/images/hero_offline_mic.jpg',
      tag: 'TINYASR · APACHE-2.0',
      title: 'Offline.\nInstant.',
      metrics: [
        (Icons.sd_storage_outlined, '~34 MB'),
        (Icons.graphic_eq_rounded, '16 kHz'),
        (Icons.cloud_off_rounded, '0 CLOUD'),
      ],
    ),
    _SlideData(
      index: '02',
      assetPath: 'assets/images/hero_language_packs.jpg',
      tag: '38 PACKS · + HINGLISH',
      title: 'Speak free.\nAny script.',
      metrics: [
        (Icons.translate_rounded, '75+ LANG'),
        (Icons.abc_rounded, 'HINGLISH'),
        (Icons.bolt_rounded, 'LIVE'),
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextOrStart() {
    final haptics = ref.read(settingsVmProvider).hapticsEnabled;
    StudioHaptics.tick(enabled: haptics);
    if (_pageIndex < _slides.length - 1) {
      unawaited(
        _pageController.nextPage(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      ref.read(appStageVmProvider.notifier).completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    final isLast = _pageIndex == _slides.length - 1;
    final active = _slides[_pageIndex];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                StudioHeaderBar(
                  indexLabel: active.index,
                  title: 'VoiceType',
                  trailing: TextButton(
                    onPressed: () {
                      StudioHaptics.tick(
                        enabled: ref.read(settingsVmProvider).hapticsEnabled,
                      );
                      ref
                          .read(appStageVmProvider.notifier)
                          .completeOnboarding();
                    },
                    child: Text(
                      'SKIP',
                      style: StudioTheme.monoStyle.copyWith(
                        color: s.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (i) {
                      StudioHaptics.tick(
                        enabled: ref.read(settingsVmProvider).hapticsEnabled,
                      );
                      setState(() => _pageIndex = i);
                    },
                    itemCount: _slides.length,
                    itemBuilder: (context, i) => _SlideBody(slide: _slides[i]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (i) {
                          final selected = i == _pageIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: selected ? 22 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: selected ? s.vermilion : s.hairline,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _nextOrStart,
                          icon: Icon(
                            isLast
                                ? Icons.mic_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: Text(isLast ? 'Open Studio' : 'Next'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.index,
    required this.assetPath,
    required this.tag,
    required this.title,
    required this.metrics,
  });

  final String index;
  final String assetPath;
  final String tag;
  final String title;
  final List<(IconData, String)> metrics;
}

class _SlideBody extends StatelessWidget {
  const _SlideBody({required this.slide});

  final _SlideData slide;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.asset(slide.assetPath, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              TallyDot(color: s.vermilion, size: 6),
              const SizedBox(width: 8),
              Text(
                slide.tag,
                style: StudioTheme.monoStyle.copyWith(
                  color: s.muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            slide.title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 36,
                  letterSpacing: -1.4,
                  height: 1.02,
                ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              for (var i = 0; i < slide.metrics.length; i++) ...[
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 8,
                      ),
                      child: Column(
                        children: [
                          Icon(slide.metrics[i].$1, size: 20, color: s.ink),
                          const SizedBox(height: 6),
                          Text(
                            slide.metrics[i].$2,
                            style: StudioTheme.monoStyle.copyWith(
                              color: s.ink,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (i < slide.metrics.length - 1) const SizedBox(width: 10),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
