import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/studio_haptics.dart';
import '../theme/studio_theme.dart';
import '../view_models/dictation_vm.dart';
import '../view_models/navigation_vm.dart';
import '../view_models/providers.dart';
import '../view_models/settings_vm.dart';
import '../widgets/floating_bubble_simulator.dart';
import 'languages_view.dart';
import 'settings_view.dart';
import 'test_lab_view.dart';

class HomeShellView extends ConsumerWidget {
  const HomeShellView({super.key});

  static const _tabs = [
    (Icons.graphic_eq_rounded, 'Dictate', TestLabView()),
    (Icons.translate_rounded, 'Languages', LanguagesView()),
    (Icons.settings_outlined, 'Settings', SettingsView()),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedTabVmProvider);
    final native = ref.watch(overlayRepositoryProvider).supportsSystemOverlay;
    final listening = ref.watch(
      dictationVmProvider.select((s) => s.isListening),
    );
    final palette = context.studio;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 760 && size.height >= 360;

    void choose(int i) {
      FocusManager.instance.primaryFocus?.unfocus();
      StudioHaptics.tick(enabled: ref.read(settingsVmProvider).hapticsEnabled);
      ref.read(selectedTabVmProvider.notifier).select(i);
    }

    Widget icon(int i) => Badge(
      backgroundColor: palette.vermilion,
      isLabelVisible: listening && i == 0 && index != 0,
      child: Icon(_tabs[i].$1),
    );

    return Stack(
      children: [
        Scaffold(
          body: SafeArea(
            bottom: wide,
            child: Row(
              children: [
                if (wide)
                  NavigationRail(
                    selectedIndex: index,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: choose,
                    destinations: [
                      for (var i = 0; i < _tabs.length; i++)
                        NavigationRailDestination(
                          icon: icon(i),
                          label: Text(_tabs[i].$2),
                        ),
                    ],
                  ),
                Expanded(
                  child: Column(
                    children: [
                      if (listening && index != 0)
                        Material(
                          color: palette.vermilionSoft,
                          child: InkWell(
                            onTap: () => choose(0),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: 20,
                                right: 8,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.mic_rounded,
                                    color: palette.vermilion,
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(child: Text('Recording')),
                                  TextButton(
                                    onPressed: () => ref
                                        .read(dictationVmProvider.notifier)
                                        .toggle(),
                                    child: const Text('Stop'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: IndexedStack(
                          index: index,
                          children: [
                            for (var i = 0; i < _tabs.length; i++)
                              TickerMode(
                                enabled: index == i,
                                child: _tabs[i].$3,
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
          bottomNavigationBar:
              wide || MediaQuery.viewInsetsOf(context).bottom > 0
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(),
                    NavigationBar(
                      selectedIndex: index,
                      onDestinationSelected: choose,
                      destinations: [
                        for (var i = 0; i < _tabs.length; i++)
                          NavigationDestination(
                            icon: icon(i),
                            label: _tabs[i].$2,
                          ),
                      ],
                    ),
                  ],
                ),
        ),
        if (!native) const FloatingBubbleSimulator(),
      ],
    );
  }
}
