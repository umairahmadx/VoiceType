import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voicetype/app.dart';
import 'package:voicetype/data/tinyasr_catalog.dart';
import 'package:voicetype/engine/tinyasr_engine.dart';
import 'package:voicetype/models/app_state.dart';
import 'package:voicetype/models/language_pack.dart';

void main() {
  group('TinyAsrCatalog', () {
    test('contains modular packs within ~28-38 MiB and 75+ entries', () {
      expect(TinyAsrCatalog.packs.length, greaterThanOrEqualTo(37));
      expect(TinyAsrCatalog.allLanguages.length, greaterThanOrEqualTo(75));

      final codes = <String>{};
      for (final pack in TinyAsrCatalog.packs) {
        expect(pack.sizeMiB, inInclusiveRange(28.0, 39.0));
        expect(pack.fileName.endsWith('.tzf.gz'), isTrue);
        for (final lang in pack.languages) {
          expect(codes.add(lang.code), isTrue, reason: 'Duplicate ${lang.code}');
          expect(lang.samplePhrase.trim(), isNotEmpty);
        }
      }
    });

    test('marks RTL scripts correctly', () {
      for (final code in ['ar', 'ur', 'fa', 'he', 'ku-Sorani']) {
        expect(
          TinyAsrCatalog.languageByCode(code).isRtl,
          isTrue,
          reason: '$code should be RTL',
        );
      }
      expect(TinyAsrCatalog.languageByCode('en').isRtl, isFalse);
      expect(TinyAsrCatalog.languageByCode('hi').isRtl, isFalse);
    });
  });

  group('TinyAsrEventParser', () {
    test('parses commit, partial, eou, and replace JSON events', () {
      const sampleJson = '''
      [
        {"type":"partial","open":[{"text":"Hel","start":0.1,"end":0.3}],"tail":[{"text":"lo","start":0.31,"end":0.5}]},
        {"type":"commit","words":[{"text":"Hello,","start":0.1,"end":0.52}]},
        {"type":"eou","at":0.95,"p":0.93},
        {"type":"replace","words":[{"text":"Hello,","start":0.1,"end":0.52},{"text":"\\n\\n","start":0.52,"end":0.52},{"text":"world.","start":0.6,"end":0.95}]}
      ]
      ''';

      final events = TinyAsrEventParser.parseJsonArray(sampleJson);
      expect(events.length, 4);
      expect(events[0], isA<TinyAsrPartialEvent>());
      expect(events[1], isA<TinyAsrCommitEvent>());
      expect(events[2], isA<TinyAsrEouEvent>());
      expect(events[3], isA<TinyAsrReplaceEvent>());

      final eou = events[2] as TinyAsrEouEvent;
      expect(eou.sentenceEnded, isTrue);
      expect(eou.probability, closeTo(0.93, 0.001));

      final replace = events[3] as TinyAsrReplaceEvent;
      expect(replace.words.length, 3);
      expect(replace.words[1].text, '\n\n');
    });

    test('returns empty list on empty input', () {
      expect(TinyAsrEventParser.parseJsonArray(''), isEmpty);
      expect(TinyAsrEventParser.parseJsonArray(null), isEmpty);
    });
  });

  group('VoiceTypeApp widget flow', () {
    testWidgets('navigates onboarding -> permissions -> test lab -> languages',
        (tester) async {
      final controller = AppController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(VoiceTypeApp(controller: controller));

      // Onboarding screen
      expect(find.text('VoiceType'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      // Permissions screen
      expect(find.text('Permissions'), findsOneWidget);
      expect(find.text('Microphone Access'), findsOneWidget);
      expect(find.text('Display Over Other Apps'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Accessibility Direct Typing'),
        200,
      );
      expect(find.text('Accessibility Direct Typing'), findsOneWidget);

      controller.grantAllDemoPermissions();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Open VoiceType Studio'),
        200,
      );
      await tester.tap(find.text('Open VoiceType Studio'));
      await tester.pumpAndSettle();

      // Test Lab screen
      expect(find.text('VoiceType Lab'), findsOneWidget);
      expect(find.text('Voice Test Studio'), findsOneWidget);
      expect(controller.permissions.grantedCount, 4);

      // Navigate to Languages tab
      await tester.tap(find.text('Languages'));
      await tester.pumpAndSettle();
      expect(find.text('Languages & Packs'), findsOneWidget);

      // Search Urdu and verify RTL tag
      await tester.enterText(find.byType(TextField).first, 'Urdu');
      await tester.pumpAndSettle();
      expect(find.text('اردو'), findsOneWidget);
      expect(find.text('RTL'), findsNWidgets(2));

      // Select Urdu and jump back to Test Lab
      await tester.tap(find.text('اردو'));
      await tester.pumpAndSettle();
      expect(find.text('VoiceType Lab'), findsOneWidget);
      expect(controller.activeLanguageCode, 'ur');

      // Toggle in-app floating Extension Flow Button simulator
      controller.setInAppBubbleSimulator(true);
      await tester.pumpAndSettle();
      expect(controller.showInAppBubbleSimulator, isTrue);

      // Navigate to Settings tab
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Flow Button & Settings'), findsOneWidget);
    });
  });
}
