import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';
import '../view_models/navigation_vm.dart';
import '../widgets/studio_components.dart';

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
      eyebrow: 'TELEGRAM TINYASR · APACHE-2.0',
      title: 'Offline voice.\nZero cloud.',
      body:
          'INT4 acoustic engine running directly on your phone CPU. Real 16 kHz audio, no servers, no keys.',
      specs: [
        ('~34 MB', 'PER PACK'),
        ('16 kHz', 'MONO PCM'),
        ('LOCAL', 'ON-DEVICE'),
      ],
    ),
    _SlideData(
      index: '02',
      assetPath: 'assets/images/hero_language_packs.jpg',
      eyebrow: '37 MODULAR PACKS · 75+ LANGUAGES',
      title: 'Keep only what\nyou speak.',
      body:
          'Pull individual language cartridges straight from Hugging Face. Hindi, Urdu, Arabic, English, Japanese, and more.',
      specs: [
        ('5.0%', 'AR WER'),
        ('7.8%', 'EN WER'),
        ('10.4%', 'HI WER'),
      ],
    ),
    _SlideData(
      index: '03',
      assetPath: 'assets/images/hero_floating_button.jpg',
      eyebrow: 'SINGLE OVERLAY · VOICE KEYBOARD',
      title: 'Tap anywhere.\nJust speak.',
      body:
          'One floating mic stays over every app, paired with the Play-Protect-safe VoiceType Keyboard for direct typing.',
      specs: [
        ('2-PASS', 'BEAM 1 / 4'),
        ('VAD', 'SILERO'),
        ('IME', 'NO A11Y'),
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextOrFinish() {
    if (_pageIndex < _slides.length - 1) {
      unawaited(
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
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
      backgroundColor: s.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                StudioHeaderBar(
                  indexLabel: active.index,
                  title: 'VoiceType',
                  trailing: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: s.muted,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () => ref
                        .read(appStageVmProvider.notifier)
                        .completeOnboarding(),
                    child: Text(
                      'SKIP',
                      style: StudioTheme.monoStyle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (i) => setState(() => _pageIndex = i),
                    itemCount: _slides.length,
                    itemBuilder: (context, index) =>
                        _SlideContent(slide: _slides[index]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (i) {
                          final selected = i == _pageIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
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
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: s.ink,
                            foregroundColor: s.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                            elevation: 0,
                          ),
                          onPressed: _nextOrFinish,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isLast ? 'SET UP PERMISSIONS' : 'CONTINUE',
                                style: StudioTheme.monoStyle.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 17),
                            ],
                          ),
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
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.specs,
  });

  final String index;
  final String assetPath;
  final String eyebrow;
  final String title;
  final String body;
  final List<(String, String)> specs;
}

class _SlideContent extends StatelessWidget {
  const _SlideContent({required this.slide});

  final _SlideData slide;

  @override
  Widget build(BuildContext context) {
    final s = context.studio;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF6F5F1),
                border: Border.all(color: s.hairline),
                borderRadius: BorderRadius.circular(16),
              ),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.asset(
                  slide.assetPath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              TallyDot(color: s.vermilion, size: 6),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  slide.eyebrow,
                  style: StudioTheme.monoStyle.copyWith(
                    color: s.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            slide.title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.3,
                  height: 1.04,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            slide.body,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: s.muted,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 22),
          StudioPanel(
            color: s.surface,
            borderRadius: 12,
            child: IntrinsicHeight(
              child: Row(
                children: [
                  for (var i = 0; i < slide.specs.length; i++) ...[
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 10,
                        ),
                        child: Column(
                          children: [
                            Text(
                              slide.specs[i].$1,
                              style: StudioTheme.monoStyle.copyWith(
                                color: s.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              slide.specs[i].$2,
                              style: StudioTheme.monoStyle.copyWith(
                                color: s.muted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (i < slide.specs.length - 1)
                      VerticalDivider(width: 1, color: s.hairline),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
