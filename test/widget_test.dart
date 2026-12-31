import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voicetype/app.dart';
import 'package:voicetype/ui/view_models/permissions_vm.dart';

void main() {
  group('VoiceTypeApp MVVM widget flow', () {
    testWidgets('onboarding goes straight to Lab (no permission wall), supports Hinglish, M3 controls, and Permissions grid',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const VoiceTypeApp(),
        ),
      );

      // Streamlined 2-slide onboarding with zero permission jargon
      expect(find.text('VOICETYPE'), findsOneWidget);
      expect(find.text('Offline.\nInstant.'), findsOneWidget);
      await tester.tap(find.text('SKIP'));
      await tester.pumpAndSettle();

      // Goes STRAIGHT to Lab (no blocking permission wall!)
      expect(find.text('LAB'), findsOneWidget);
      expect(find.text('Floating Mic'), findsOneWidget);
      expect(find.text('Hinglish'), findsOneWidget);

      // Open Permissions 2x2 grid on demand via shield button
      await tester.tap(find.byTooltip('Permissions (0/4)'));
      await tester.pumpAndSettle();
      expect(find.text('PERMISSIONS'), findsOneWidget);
      expect(find.text('Mic'), findsOneWidget);
      expect(find.text('Keyboard'), findsOneWidget);

      container.read(permissionsVmProvider.notifier).grantAllDemo();
      await tester.pumpAndSettle();
      expect(container.read(permissionsVmProvider).grantedCount, 4);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Navigate to Languages tab & verify Hinglish + Urdu RTL
      await tester.tap(find.text('Languages'));
      await tester.pumpAndSettle();
      expect(find.text('LANGUAGES'), findsOneWidget);
      expect(find.text('Hinglish / Tenglish (Native)'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Urdu');
      await tester.pumpAndSettle();
      expect(find.text('اردو'), findsOneWidget);
      expect(find.text('RTL'), findsNWidgets(2));

      // Select Urdu and jump back to Lab
      await tester.tap(find.text('اردو'));
      await tester.pumpAndSettle();
      expect(find.text('LAB'), findsOneWidget);

      // Navigate to Settings tab and verify predefined SegmentedButtons & toggles
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('SETTINGS'), findsOneWidget);
      expect(find.text('Haptic feedback'), findsOneWidget);
      expect(find.text('Hinglish transliteration'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Second-pass beam width'),
        200,
      );
      expect(find.text('1 · Fast'), findsOneWidget);
      expect(find.text('4 · Accurate'), findsOneWidget);
    });
  });
}
