import 'package:material_ui/material_ui.dart';

import '../models/app_state.dart';
import '../widgets/floating_bubble_simulator.dart';
import 'languages_screen.dart';
import 'settings_screen.dart';
import 'test_lab_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final wide = MediaQuery.sizeOf(context).width >= 760;

    final screens = [
      TestLabScreen(
        controller: c,
        onOpenLanguages: () => setState(() => _index = 1),
      ),
      LanguagesScreen(
        controller: c,
        onLanguageSelected: () => setState(() => _index = 0),
      ),
      SettingsScreen(controller: c),
    ];

    const titles = [
      'VoiceType Lab',
      'Languages & Packs',
      'Flow Button & Settings',
    ];

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text(
              titles[_index],
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              IconButton(
                tooltip: c.showInAppBubbleSimulator
                    ? 'Hide floating button preview'
                    : 'Show floating button preview',
                onPressed: () =>
                    c.setInAppBubbleSimulator(!c.showInAppBubbleSimulator),
                icon: Icon(
                  c.showInAppBubbleSimulator
                      ? Icons.bubble_chart_rounded
                      : Icons.bubble_chart_outlined,
                ),
              ),
              IconButton(
                tooltip: 'Permissions checklist',
                onPressed: c.reopenPermissions,
                icon: const Icon(Icons.shield_outlined),
              ),
            ],
          ),
          body: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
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
              Expanded(
                child: IndexedStack(index: _index, children: screens),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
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
        FloatingBubbleSimulator(controller: c),
      ],
    );
  }
}
