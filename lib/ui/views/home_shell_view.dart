import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/providers.dart';
import '../widgets/floating_bubble_simulator.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedTabVmProvider);
    final overlayMode = ref.watch(overlayVmProvider.select((s) => s.mode));
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    // Keep DictationViewModel alive across all Studio tabs so native overlay
    // and IME events always reach the dictation coordinator.
    ref.watch(dictationVmProvider.select((s) => s.isListening));

    final wide = MediaQuery.sizeOf(context).width >= 760;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text(
              _titles[index],
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              if (!supportsOverlay)
                IconButton(
                  tooltip: overlayMode == OverlayMode.simulator
                      ? 'Hide floating button preview'
                      : 'Show floating button preview',
                  onPressed: () => ref
                      .read(overlayVmProvider.notifier)
                      .setSimulatorVisible(overlayMode != OverlayMode.simulator),
                  icon: Icon(
                    overlayMode == OverlayMode.simulator
                        ? Icons.bubble_chart_rounded
                        : Icons.bubble_chart_outlined,
                  ),
                ),
              IconButton(
                tooltip: 'Permissions checklist',
                onPressed: () =>
                    ref.read(appStageVmProvider.notifier).openPermissions(),
                icon: const Icon(Icons.shield_outlined),
              ),
            ],
          ),
          body: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (i) =>
                      ref.read(selectedTabVmProvider.notifier).select(i),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.mic_none_rounded),
                      selectedIcon: Icon(Icons.mic_rounded),
                      label: Text('Test Lab'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.translate_rounded),
                      selectedIcon: Icon(Icons.translate_rounded),
                      label: Text('Languages'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.tune_rounded),
                      selectedIcon: Icon(Icons.tune_rounded),
                      label: Text('Settings'),
                    ),
                  ],
                ),
              const Expanded(
                child: _ActiveTabBody(),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: (i) =>
                      ref.read(selectedTabVmProvider.notifier).select(i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.mic_none_rounded),
                      selectedIcon: Icon(Icons.mic_rounded),
                      label: 'Test Lab',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.translate_rounded),
                      selectedIcon: Icon(Icons.translate_rounded),
                      label: 'Languages',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.tune_rounded),
                      selectedIcon: Icon(Icons.tune_rounded),
                      label: 'Settings',
                    ),
                  ],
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
