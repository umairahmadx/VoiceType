import 'package:material_ui/material_ui.dart';

import 'models/app_state.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/permissions_screen.dart';

class VoiceTypeApp extends StatefulWidget {
  const VoiceTypeApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<VoiceTypeApp> createState() => _VoiceTypeAppState();
}

class _VoiceTypeAppState extends State<VoiceTypeApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    _controller.refreshPermissions();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0D9488);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'VoiceType',
          debugShowCheckedModeBanner: false,
          themeMode: _controller.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: .fromSeed(seedColor: seed, brightness: .light),
            scaffoldBackgroundColor: const Color(0xFFF4F7F7),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: .fromSeed(seedColor: seed, brightness: .dark),
            scaffoldBackgroundColor: const Color(0xFF0B1215),
          ),
          home: switch (_controller.stage) {
            AppStage.onboarding => OnboardingScreen(controller: _controller),
            AppStage.permissions => PermissionsScreen(controller: _controller),
            AppStage.studio => HomeShell(controller: _controller),
          },
        );
      },
    );
  }
}
