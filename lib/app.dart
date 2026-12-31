import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'domain/app_states.dart';
import 'ui/view_models/navigation_vm.dart';
import 'ui/view_models/packs_vm.dart';
import 'ui/view_models/permissions_vm.dart';
import 'ui/view_models/providers.dart';
import 'ui/view_models/settings_vm.dart';
import 'ui/views/home_shell_view.dart';
import 'ui/views/onboarding_view.dart';
import 'ui/views/permissions_view.dart';

/// Root app widget.
///
/// Only watches `themePreference` and `stage`, so 90ms/280ms download and
/// dictation updates NEVER rebuild `MaterialApp` or regenerate `ColorScheme`.
/// Refreshes Android permissions, disk packs, and native TinyASR status
/// automatically on launch and `AppLifecycleState.resumed`.
class VoiceTypeApp extends ConsumerStatefulWidget {
  const VoiceTypeApp({super.key});

  @override
  ConsumerState<VoiceTypeApp> createState() => _VoiceTypeAppState();
}

class _VoiceTypeAppState extends ConsumerState<VoiceTypeApp>
    with WidgetsBindingObserver {
  static const _seed = Color(0xFF0D9488);
  static final ThemeData _lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: .fromSeed(seedColor: _seed, brightness: .light),
    scaffoldBackgroundColor: const Color(0xFFF4F7F7),
  );
  static final ThemeData _darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: .fromSeed(seedColor: _seed, brightness: .dark),
    scaffoldBackgroundColor: const Color(0xFF0B1215),
  );

  void _refreshPlatformState() {
    unawaited(ref.read(permissionsVmProvider.notifier).refresh());
    unawaited(ref.read(packsVmProvider.notifier).syncFromDisk());
    unawaited(ref.read(nativeEngineStatusProvider.notifier).refresh());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshPlatformState();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPlatformState();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themePref = ref.watch(
      settingsVmProvider.select((s) => s.themePreference),
    );
    final stage = ref.watch(appStageVmProvider);

    final themeMode = switch (themePref) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };

    return MaterialApp(
      title: 'VoiceType',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      home: switch (stage) {
        AppStage.onboarding => const OnboardingView(),
        AppStage.permissions => const PermissionsView(),
        AppStage.studio => const HomeShellView(),
      },
    );
  }
}
