import 'package:flutter_test/flutter_test.dart';
import 'package:voicetype/domain/hinglish_transliterator.dart';
import 'package:voicetype/domain/language_pack.dart';
import 'package:voicetype/domain/text_delta.dart';
import 'package:voicetype/domain/tinyasr_catalog.dart';
import 'package:voicetype/domain/tinyasr_event_parser.dart';

void main() {
  group('TinyAsrCatalog', () {
    test('contains modular packs within ~28-38 MiB and 75+ entries', () {
      expect(TinyAsrCatalog.packs.length, greaterThanOrEqualTo(37));
      expect(TinyAsrCatalog.allLanguages.length, greaterThanOrEqualTo(75));
      expect(TinyAsrCatalog.preloadedPackIds, isNotEmpty);

      final codes = <String>{};
      for (final pack in TinyAsrCatalog.packs) {
        expect(pack.sizeMiB, inInclusiveRange(28.0, 39.0));
        expect(pack.fileName.endsWith('.tzf.gz'), isTrue);
        expect(TinyAsrCatalog.packByIdOrNull(pack.id), same(pack));
        for (final lang in pack.languages) {
          expect(codes.add(lang.code), isTrue, reason: 'Duplicate ${lang.code}');
          expect(lang.samplePhrase.trim(), isNotEmpty);
        }
      }
      expect(TinyAsrCatalog.packByIdOrNull('non-existent'), isNull);
      expect(
        () => TinyAsrCatalog.packById('non-existent'),
        throwsArgumentError,
      );
    });

    test('marks RTL and unspaced scripts correctly', () {
      for (final code in ['ar', 'ur', 'fa', 'he', 'ku-Sorani']) {
        expect(TinyAsrCatalog.languageByCode(code).isRtl, isTrue);
      }
      for (final code in ['zh-Hans', 'zh-Hant', 'ja', 'th', 'km', 'my']) {
        expect(TinyAsrCatalog.languageByCode(code).usesSpaces, isFalse);
      }
      expect(TinyAsrCatalog.languageByCode('en').usesSpaces, isTrue);
    });
  });

  group('TextDeltaTracker & ScriptTextFormatter', () {
    test('produces incremental append-only deltas without quadratic duplication', () {
      final tracker = TextDeltaTracker();
      expect(tracker.nextAppendDelta(''), '');
      expect(tracker.nextAppendDelta('Hello'), 'Hello');
      expect(tracker.nextAppendDelta('Hello'), ''); // no-op tick
      expect(tracker.nextAppendDelta('Hello world'), ' world');
      expect(tracker.nextAppendDelta('Hello world!'), '!');
    });

    test('returns null on non-prefix rewrite (tinypar replace pass)', () {
      final tracker = TextDeltaTracker();
      expect(tracker.nextAppendDelta('Hello world foo bar'), 'Hello world foo bar');
      expect(tracker.nextAppendDelta('Hello world\n\nfoo bar'), isNull);
      expect(tracker.nextAppendDelta('Hello world\n\nfoo bar'), '');
    });

    test('formats spaced, punctuation, and unspaced CJK scripts cleanly', () {
      const english = [
        WordTimestamp(text: 'Hello', start: 0.0, end: 0.2),
        WordTimestamp(text: ',', start: 0.2, end: 0.3),
        WordTimestamp(text: 'world', start: 0.3, end: 0.5),
        WordTimestamp(text: '.', start: 0.5, end: 0.6),
      ];
      expect(
        ScriptTextFormatter.joinTokens(english, usesSpaces: true),
        'Hello, world.',
      );

      const cjk = [
        WordTimestamp(text: '你好', start: 0.0, end: 0.3),
        WordTimestamp(text: '世界', start: 0.3, end: 0.6),
      ];
      expect(ScriptTextFormatter.joinTokens(cjk, usesSpaces: false), '你好世界');
      expect(
        ScriptTextFormatter.joinPartial(
          const [WordTimestamp(text: '！', start: 0.6, end: 0.7)],
          existingCommitted: '你好世界',
          usesSpaces: false,
        ),
        '！',
      );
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
      expect((events[2] as TinyAsrEouEvent).sentenceEnded, isTrue);
    });

    test('never throws on malformed JSON or wrong field types', () {
      expect(TinyAsrEventParser.parseJsonArray('{not valid json'), isEmpty);
      expect(TinyAsrEventParser.parseJsonArray('{"type":"commit"}'), isEmpty);
      expect(TinyAsrEventParser.parseJsonArray(''), isEmpty);
      expect(TinyAsrEventParser.parseJsonArray(null), isEmpty);
      final parsed = TinyAsrEventParser.parseJsonArray(
        '[{"type":"commit","words":[{"text":123},{"text":"ok","start":2.0,"end":1.0}]}]',
      );
      expect(parsed.length, 1);
      final words = (parsed.first as TinyAsrCommitEvent).words;
      expect(words.length, 1);
      expect(words.first.text, 'ok');
      expect(words.first.end, 2.0); // clamped >= start
    });
  });

  group('Hinglish support', () {
    test('catalog includes native Hinglish/Tenglish pack mapped to en slot', () {
      final pack = TinyAsrCatalog.packById('vani-en-hi-te-roman');
      expect(pack.huggingFaceUrl, contains('Hithere07/vani-tinyasr-en-hi-te-roman'));
      expect(pack.sizeMiB, closeTo(32.9, 0.2));
      final hinglish = TinyAsrCatalog.languageByCode('hi-Latn');
      expect(hinglish.effectiveEngineCode, 'en');
      expect(hinglish.packId, 'vani-en-hi-te-roman');
    });

    test('transliterates Hindi Devanagari to natural Hinglish offline', () {
      expect(
        HinglishTransliterator.toHinglish('नमस्ते, आप कैसे हैं?'),
        'namaste, aap kaise hain?',
      );
      expect(
        HinglishTransliterator.toHinglish('भाई कल meeting 5 PM confirm कर देना।'),
        'bhai kal meeting 5 PM confirm kar dena.',
      );
      expect(
        HinglishTransliterator.toHinglish('यह बहुत अच्छा है।'),
        'yeh bahut achha hai.',
      );
      expect(
        HinglishTransliterator.toHinglish('Already English 123'),
        'Already English 123',
      );
    });
  });
}
