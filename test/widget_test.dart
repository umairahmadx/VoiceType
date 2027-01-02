import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voicetype/app.dart';
import 'package:voicetype/domain/app_states.dart';
import 'package:voicetype/domain/language_pack.dart';
import 'package:voicetype/ui/view_models/dictation_vm.dart';
import 'package:voicetype/ui/view_models/navigation_vm.dart';
import 'package:voicetype/ui/view_models/packs_vm.dart';
import 'package:voicetype/ui/view_models/permissions_vm.dart';
import 'package:voicetype/ui/view_models/settings_vm.dart';

class _Installed extends PacksViewModel {
  @override
  PacksState build() => const PacksState(
    installedPackIds: {'hi-mr-ur', 'en-ru-uk'},
    activeLanguageCode: 'hi',
    diskSynced: true,
  );
  @override
  Future<void> syncFromDisk() async {}
}

class _Recorded extends DictationViewModel {
  @override
  DictationState build() => DictationState(
    committedText: 'Kal ki meeting',
    lastSessionDurationMs: 2620,
    committedWords: [
      for (var i = 0; i < 25; i++)
        WordTimestamp(text: 'Word $i', start: i * .1, end: (i + 1) * .1),
    ],
  );

  void record() => state = state.copyWith(isListening: true);
}

Future<ProviderContainer> mount(
  WidgetTester tester, {
  Size size = const Size(390, 824),
  double scale = 1,
  bool intro = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final c = ProviderContainer(
    overrides: [
      packsVmProvider.overrideWith(_Installed.new),
      dictationVmProvider.overrideWith(_Recorded.new),
    ],
  );
  addTearDown(c.dispose);
  if (!intro) c.read(appStageVmProvider.notifier).completeOnboarding();
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const VoiceTypeApp()),
  );
  await tester.pumpAndSettle();
  return c;
}

Future<void> tap(WidgetTester t, Finder finder) async {
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Onboarding opens the recorder with permissions on demand', (
    t,
  ) async {
    final c = await mount(t, intro: true);
    expect(find.text('VOICETYPE'), findsOneWidget);
    expect(find.text('Offline.\nInstant.'), findsOneWidget);
    await tap(t, find.text('SKIP'));
    expect(find.text('Transcript'), findsOneWidget);
    await tap(t, find.byTooltip('Permissions (0/4)'));
    expect(find.text('PERMISSIONS'), findsOneWidget);
    expect(find.text('Mic'), findsOneWidget);
    expect(find.text('Keyboard'), findsOneWidget);
    c.read(permissionsVmProvider.notifier).grantAllDemo();
    await t.pumpAndSettle();
    expect(c.read(permissionsVmProvider).grantedCount, 4);
    await tap(t, find.byIcon(Icons.close_rounded));
    expect(find.text('Dictate'), findsOneWidget);
  });

  testWidgets('Native-script search, installed selection and filter reset', (
    t,
  ) async {
    final c = await mount(t);
    await tap(t, find.text('Languages'));
    expect(find.text('Installed (6)'), findsOneWidget);
    expect(find.text('Hinglish, Tenglish'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'اردو');
    await t.pumpAndSettle();
    expect(find.text('Urdu'), findsOneWidget);
    expect(find.text('Hindi'), findsNothing);
    expect(find.text('RTL'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('ur')));
    expect(c.read(packsVmProvider).activeLanguageCode, 'ur');
    expect(find.text('Transcript'), findsOneWidget);
    await tap(t, find.text('Languages'));
    await tap(t, find.byTooltip('Filter languages'));
    await tap(t, find.text('Right-to-left scripts'));
    await t.ensureVisible(find.text('Apply filters'));
    await t.pumpAndSettle();
    await tap(t, find.text('Apply filters'));
    expect(find.text('Installed (1)'), findsOneWidget);
    await tap(t, find.byTooltip('Clear filters'));
    expect(find.text('Installed (6)'), findsOneWidget);
    await tap(t, find.text('Manage'));
    expect(find.text('On-device storage'), findsOneWidget);
  });

  testWidgets(
    'All word timings are reachable and clear requires confirmation',
    (t) async {
      final c = await mount(t);
      expect(find.text('Word 0'), findsNothing);
      await tap(t, find.text('Word timings'));
      expect(find.text('Word 0'), findsOneWidget);
      await t.drag(find.byType(ListView).last, const Offset(0, -1100));
      await t.pumpAndSettle();
      expect(find.text('Word 24'), findsOneWidget);
      await tap(t, find.byTooltip('Close'));
      await tap(t, find.byTooltip('Clear transcript'));
      await tap(t, find.text('Cancel'));
      expect(c.read(dictationVmProvider).committedText, isNotEmpty);
      await tap(t, find.byTooltip('Clear transcript'));
      await tap(t, find.text('Clear'));
      expect(c.read(dictationVmProvider).committedText, isEmpty);
    },
  );

  testWidgets('Dictation options use the same values across screens', (
    t,
  ) async {
    final c = await mount(t);
    await tap(t, find.text('Hinglish'));
    expect(c.read(settingsVmProvider).engine.hinglishTransliterate, isTrue);
    await tap(t, find.byTooltip('Quick controls'));
    await tap(t, find.text('Custom words'));
    await t.enterText(find.byType(TextField), 'Mumbai, Delhi');
    await tap(t, find.text('Save words'));
    await tap(t, find.byTooltip('Close'));
    expect(c.read(settingsVmProvider).engine.contextBiasing, 'Mumbai, Delhi');
    await tap(t, find.text('Settings'));
    await tap(t, find.text('Dark'));
    expect(c.read(settingsVmProvider).themePreference, AppThemePreference.dark);
    expect(find.text('Haptic feedback'), findsOneWidget);
    await t.ensureVisible(find.text('Recognition'));
    await t.pumpAndSettle();
    await tap(t, find.text('Recognition'));
    await tap(t, find.text('Fast'));
    await tap(t, find.byTooltip('Close'));
    await tap(t, find.text('Auto paragraphs'));
    expect(c.read(settingsVmProvider).engine.beamWidth, 1);
    expect(c.read(settingsVmProvider).engine.useTinyPar, isFalse);
    await tap(t, find.text('Floating mic'));
    expect(find.text('Opacity'), findsNothing);
  });

  testWidgets('Stop remains available when navigating mid-recording', (
    t,
  ) async {
    final c = await mount(t);
    (c.read(dictationVmProvider.notifier) as _Recorded).record();
    await t.pump(const Duration(milliseconds: 300));
    await tap(t, find.text('Settings'));
    expect(find.text('Recording'), findsOneWidget);
    await tap(t, find.text('Stop'));
    expect(c.read(dictationVmProvider).isListening, isFalse);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 720), 1.35),
    (const Size(360, 740), 2.0),
    (const Size(740, 360), 1.0),
    (const Size(980, 720), 1.0),
  ]) {
    testWidgets('All three tabs at $size with text scale $scale', (t) async {
      final c = await mount(t, size: size, scale: scale);
      for (final i in [0, 1, 2]) {
        c.read(selectedTabVmProvider.notifier).select(i);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    });
  }
}
