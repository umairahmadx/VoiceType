import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/app_states.dart';
import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/overlay_vm.dart';
import '../view_models/permissions_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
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

  static const _titles = ['Lab', 'Languages', 'Settings'];
  static const _indices = ['01', '02', '03'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedTabVmProvider);
    final overlayMode = ref.watch(overlayVmProvider.select((s) => s.mode));
    final supportsOverlay =
        ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final haptics = ref.watch(settingsVmProvider.select((s) => s.hapticsEnabled));
    final isListening =
        ref.watch(dictationVmProvider.select((s) => s.isListening));
    final permsCount =
        ref.watch(permissionsVmProvider.select((s) => s.grantedCount));
    final s = context.studio;
    final wide = MediaQuery.sizeOf(context).width >= 760;

    void onTab(int i) {
      StudioHaptics.tick(enabled: haptics);
      ref.read(selectedTabVmProvider.notifier).select(i);
    }

    return Stack(
      children: [
        Scaffold(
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
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (!supportsOverlay)
                        IconButton(
                          tooltip: 'Preview puck',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            StudioHaptics.tick(enabled: haptics);
                            ref
                                .read(overlayVmProvider.notifier)
                                .setSimulatorVisible(
                                  overlayMode != OverlayMode.simulator,
                                );
                          },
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
                        tooltip: 'Permissions ($permsCount/4)',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          StudioHaptics.tick(enabled: haptics);
                          ref
                              .read(appStageVmProvider.notifier)
                              .openPermissions();
                        },
                        icon: Badge.count(
                          count: 4 - permsCount,
                          isLabelVisible: permsCount < 4,
                          backgroundColor: s.vermilion,
                          textColor: Colors.white,
                          child: const Icon(Icons.shield_outlined, size: 19),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      if (wide)
                        NavigationRail(
                          selectedIndex: index,
                          onDestinationSelected: onTab,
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
                      const Expanded(child: _ActiveTabBody()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: s.hairline)),
                  ),
                  child: NavigationBar(
                    selectedIndex: index,
                    onDestinationSelected: onTab,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.graphic_eq_rounded),
                        label: 'Lab',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.translate_rounded),
                        label: 'Languages',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.tune_rounded),
                        label: 'Settings',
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
