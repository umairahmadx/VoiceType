import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/providers.dart';
import '../widgets/floating_bubble_simulator.dart';
import '../widgets/studio_components.dart';
import 'languages_view.dart';
import 'settings_view.dart';
import 'test_lab_view.dart';

class HomeShellView extends ConsumerWidget {
  const HomeShellView({super.key});

  static const _screens = [
    TestLabView(),
    LanguagesView(),
    SettingsView(),
  ];

  static const _titles = [
    'VoiceType Lab',
    'Languages & Packs',
    'Flow Button & Settings',
  ];

  static const _indices = ['02', '03', '04'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedTabVmProvider);
    final overlayMode = ref.watch(overlayVmProvider.select((s) => s.mode));
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    // Keep DictationViewModel alive across all Studio tabs so native overlay
    // and IME events always reach the dictation coordinator.
    final isListening =
        ref.watch(dictationVmProvider.select((s) => s.isListening));
    final s = context.studio;
    final wide = MediaQuery.sizeOf(context).width >= 760;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: s.canvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                StudioHeaderBar(
                  indexLabel: _indices[index],
                  title: _titles[index],
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isListening) ...[
                        TallyDot(color: s.vermilion, size: 7),
                        const SizedBox(width: 5),
                        Text(
                          'REC',
                          style: StudioTheme.monoStyle.copyWith(
                            color: s.vermilion,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      if (!supportsOverlay)
                        IconButton(
                          tooltip: overlayMode == OverlayMode.simulator
                              ? 'Hide preview button'
                              : 'Show preview button',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => ref
                              .read(overlayVmProvider.notifier)
                              .setSimulatorVisible(
                                overlayMode != OverlayMode.simulator,
                              ),
                          icon: Icon(
                            overlayMode == OverlayMode.simulator
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            size: 19,
                            color: overlayMode == OverlayMode.simulator
                                ? s.vermilion
                                : s.muted,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Permissions checklist',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => ref
                            .read(appStageVmProvider.notifier)
                            .openPermissions(),
                        icon: Icon(
                          Icons.shield_outlined,
                          size: 19,
                          color: s.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      if (wide)
                        Container(
                          decoration: BoxDecoration(
                            color: s.canvas,
                            border: Border(
                              right: BorderSide(color: s.hairline),
                            ),
                          ),
                          child: NavigationRail(
                            backgroundColor: s.canvas,
                            selectedIndex: index,
                            indicatorColor: s.ink,
                            selectedIconTheme: IconThemeData(color: s.surface),
                            unselectedIconTheme: IconThemeData(color: s.muted),
                            selectedLabelTextStyle: TextStyle(
                              color: s.ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                            unselectedLabelTextStyle: TextStyle(
                              color: s.muted,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5,
                            ),
                            onDestinationSelected: (i) => ref
                                .read(selectedTabVmProvider.notifier)
                                .select(i),
                            labelType: NavigationRailLabelType.all,
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.graphic_eq_rounded),
                                label: Text('Lab'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.translate_rounded),
                                label: Text('Languages'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.tune_rounded),
                                label: Text('Settings'),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: Stack(
                          children: [
                            const _ActiveTabBody(),
                            if (!wide)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: StudioFloatingNav(
                                  selectedIndex: index,
                                  onSelect: (i) => ref
                                      .read(selectedTabVmProvider.notifier)
                                      .select(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!supportsOverlay) const FloatingBubbleSimulator(),
      ],
    );
  }
}

class _ActiveTabBody extends ConsumerWidget {
  const _ActiveTabBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedTabVmProvider);
    return IndexedStack(
      index: index,
      children: HomeShellView._screens,
    );
  }
}
