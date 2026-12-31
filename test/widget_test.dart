import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voicetype/app.dart';
import 'package:voicetype/ui/view_models/permissions_vm.dart';

void main() {
  group('VoiceTypeApp MVVM widget flow', () {
    testWidgets('navigates onboarding -> permissions -> test lab -> languages -> settings',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const VoiceTypeApp(),
        ),
      );

      // Onboarding screen
      expect(find.text('VOICETYPE'), findsOneWidget);
      expect(find.text('Offline voice.\nZero cloud.'), findsOneWidget);
      await tester.tap(find.text('SKIP'));
      await tester.pumpAndSettle();

      // Permissions screen
      expect(find.text('PERMISSIONS'), findsOneWidget);
      expect(find.text('Microphone Access'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('VoiceType Voice Keyboard (IME)'),
        200,
      );
      expect(find.text('VoiceType Voice Keyboard (IME)'), findsOneWidget);

      container.read(permissionsVmProvider.notifier).grantAllDemo();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Open VoiceType Studio'),
        200,
      );
      await tester.tap(find.text('Open VoiceType Studio'));
      await tester.pumpAndSettle();

      // Test Lab screen
      expect(find.text('VOICETYPE LAB'), findsOneWidget);
      expect(find.text('VOICE TEST STUDIO'), findsOneWidget);
      expect(container.read(permissionsVmProvider).grantedCount, 4);

      // Navigate to Languages tab
      await tester.tap(find.text('Languages'));
      await tester.pumpAndSettle();
      expect(find.text('LANGUAGES & PACKS'), findsOneWidget);

      // Search Urdu and verify RTL badge
      await tester.enterText(find.byType(TextField).first, 'Urdu');
      await tester.pumpAndSettle();
      expect(find.text('اردو'), findsOneWidget);
      expect(find.text('RTL'), findsNWidgets(2));

      // Select Urdu and jump back to Test Lab
      await tester.tap(find.text('اردو'));
      await tester.pumpAndSettle();
      expect(find.text('VOICETYPE LAB'), findsOneWidget);

      // Navigate to Settings tab and verify beam width selector is visible
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('FLOW BUTTON & SETTINGS'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Second-pass beam width'),
        200,
      );
      expect(find.text('1 · Fast'), findsOneWidget);
      expect(find.text('4 · Accurate'), findsOneWidget);
    });
  });
}
