/// Pure-Dart, zero-dependency, offline Devanagari -> Hinglish (Roman Hindi)
/// transliterator with everyday chat-spelling overrides and Ohala schwa
/// deletion so spoken Hindi types cleanly in English letters in < 0.1 ms.
class HinglishTransliterator {
  HinglishTransliterator._();

  static const Map<String, String> _wordOverrides = {
    'है': 'hai',
    'हैं': 'hain',
    'हूँ': 'hoon',
    'हूं': 'hoon',
    'था': 'tha',
    'थी': 'thi',
    'थे': 'the',
    'नहीं': 'nahi',
    'नही': 'nahi',
    'ना': 'na',
    'क्या': 'kya',
    'क्यों': 'kyun',
    'कैसे': 'kaise',
    'कैसा': 'kaisa',
    'कैसी': 'kaisi',
    'कहाँ': 'kahan',
    'कहां': 'kahan',
    'कब': 'kab',
    'कौन': 'kaun',
    'मैं': 'main',
    'में': 'mein',
    'मेरा': 'mera',
    'मेरी': 'meri',
    'मेरे': 'mere',
    'मुझे': 'mujhe',
    'मुझको': 'mujhko',
    'हम': 'hum',
    'हमारा': 'hamara',
    'हमारी': 'hamari',
    'हमारे': 'hamare',
    'हमें': 'humein',
    'आप': 'aap',
    'आपका': 'aapka',
    'आपकी': 'aapki',
    'आपके': 'aapke',
    'तुम': 'tum',
    'तुम्हारा': 'tumhara',
    'तू': 'tu',
    'तेरा': 'tera',
    'यह': 'yeh',
    'ये': 'ye',
    'वह': 'woh',
    'वो': 'wo',
    'इस': 'is',
    'उस': 'us',
    'और': 'aur',
    'या': 'ya',
    'पर': 'par',
    'पे': 'pe',
    'से': 'se',
    'को': 'ko',
    'का': 'ka',
    'की': 'ki',
    'के': 'ke',
    'भी': 'bhi',
    'ही': 'hi',
    'तो': 'toh',
    'जो': 'jo',
    'बहुत': 'bahut',
    'अच्छा': 'achha',
    'अच्छी': 'achhi',
    'अच्छे': 'achhe',
    'ठीक': 'theek',
    'नमस्ते': 'namaste',
    'नमस्कार': 'namaskar',
    'शुक्रिया': 'shukriya',
    'धन्यवाद': 'dhanyavaad',
    'हाँ': 'haan',
    'हां': 'haan',
    'जी': 'ji',
    'भाई': 'bhai',
    'दोस्त': 'dost',
    'यार': 'yaar',
    'कल': 'kal',
    'आज': 'aaj',
    'अभी': 'abhi',
    'अब': 'ab',
    'फिर': 'phir',
    'थोड़ा': 'thoda',
    'ज्यादा': 'zyada',
    'ज़्यादा': 'zyada',
    'करना': 'karna',
    'करो': 'karo',
    'कर': 'kar',
    'रहा': 'raha',
    'रही': 'rahi',
    'रहे': 'rahe',
    'होगा': 'hoga',
    'होगी': 'hogi',
    'होंगे': 'honge',
    'गया': 'gaya',
    'गयी': 'gayi',
    'गई': 'gayi',
    'गये': 'gaye',
    'गए': 'gaye',
    'देना': 'dena',
    'लेना': 'lena',
    'आना': 'aana',
    'जाना': 'jana',
    'बोलना': 'bolna',
    'सुनो': 'suno',
    'देखो': 'dekho',
    'चलो': 'chalo',
    'चाहिए': 'chahiye',
    'सकता': 'sakta',
    'सकती': 'sakti',
    'सकते': 'sakte',
    'लिए': 'liye',
    'साथ': 'saath',
    'बाद': 'baad',
    'पहले': 'pehle',
    'पास': 'paas',
    'घर': 'ghar',
    'काम': 'kaam',
    'बात': 'baat',
    'समय': 'samay',
    'पैसा': 'paisa',
    'पानी': 'paani',
    'खाना': 'khaana',
    'चाय': 'chay',
    'सीधे': 'seedhe',
    'बिना': 'bina',
  };

  static const Map<int, String> _consonants = {
    0x0915: 'k',
    0x0916: 'kh',
    0x0917: 'g',
    0x0918: 'gh',
    0x0919: 'ng',
    0x091A: 'ch',
    0x091B: 'chh',
    0x091C: 'j',
    0x091D: 'jh',
    0x091E: 'ny',
    0x091F: 't',
    0x0920: 'th',
    0x0921: 'd',
    0x0922: 'dh',
    0x0923: 'n',
    0x0924: 't',
    0x0925: 'th',
    0x0926: 'd',
    0x0927: 'dh',
    0x0928: 'n',
    0x0929: 'n',
    0x092A: 'p',
    0x092B: 'ph',
    0x092C: 'b',
    0x092D: 'bh',
    0x092E: 'm',
    0x092F: 'y',
    0x0930: 'r',
    0x0931: 'r',
    0x0932: 'l',
    0x0933: 'l',
    0x0934: 'l',
    0x0935: 'v',
    0x0936: 'sh',
    0x0937: 'sh',
    0x0938: 's',
    0x0939: 'h',
    // Nukta consonants
    0x0958: 'q',
    0x0959: 'kh',
    0x095A: 'gh',
    0x095B: 'z',
    0x095C: 'r',
    0x095D: 'rh',
    0x095E: 'f',
    0x095F: 'y',
  };

  static const Map<int, String> _nuktaOverrides = {
    0x0915: 'q',
    0x0916: 'kh',
    0x0917: 'gh',
    0x091C: 'z',
    0x0921: 'r',
    0x0922: 'rh',
    0x092B: 'f',
    0x092F: 'y',
  };

  static const Map<int, String> _vowels = {
    0x0905: 'a',
    0x0906: 'aa',
    0x0907: 'i',
    0x0908: 'ee',
    0x0909: 'u',
    0x090A: 'oo',
    0x090B: 'ri',
    0x090F: 'e',
    0x0910: 'ai',
    0x0913: 'o',
    0x0914: 'au',
    0x090D: 'e',
    0x0911: 'o',
  };

  static const Map<int, String> _matras = {
    0x093E: 'a',
    0x093F: 'i',
    0x0940: 'i',
    0x0941: 'u',
    0x0942: 'oo',
    0x0943: 'ri',
    0x0947: 'e',
    0x0948: 'ai',
    0x094B: 'o',
    0x094C: 'au',
    0x0945: 'e',
    0x0949: 'o',
  };

  static final RegExp _devanagariToken = RegExp(r'[\u0900-\u097F]+');

  static bool containsDevanagari(String input) =>
      _devanagariToken.hasMatch(input);

  static String toHinglish(String input) {
    if (!containsDevanagari(input)) return input;
    return input.replaceAllMapped(_devanagariToken, (match) {
      final token = match.group(0)!;
      if (token == '।' || token == '॥') return '.';
      final override = _wordOverrides[token];
      if (override != null) return override;
      return _transliterateWord(token);
    }).replaceAll('।', '.').replaceAll('॥', '.');
  }

  static String _transliterateWord(String word) {
    final runes = word.runes.toList();
    final out = StringBuffer();
    final n = runes.length;

    for (var i = 0; i < n; i++) {
      final r = runes[i];
      if (r == 0x0964 || r == 0x0965) {
        out.write('.');
        continue;
      }
      if (r == 0x094D || r == 0x093C) {
        continue;
      }
      if (r == 0x0902 || r == 0x0901) {
        final next = (i + 1 < n) ? runes[i + 1] : 0;
        if (next == 0x092A ||
            next == 0x092B ||
            next == 0x092C ||
            next == 0x092D) {
          out.write('m');
        } else {
          out.write('n');
        }
        continue;
      }
      if (r == 0x0903) {
        out.write('h');
        continue;
      }

      final indVowel = _vowels[r];
      if (indVowel != null) {
        out.write(indVowel);
        continue;
      }

      final baseConsonant = _consonants[r];
      if (baseConsonant != null) {
        var cons = baseConsonant;
        var nextIdx = i + 1;
        if (nextIdx < n && runes[nextIdx] == 0x093C) {
          cons = _nuktaOverrides[r] ?? cons;
          i = nextIdx;
          nextIdx = i + 1;
        }
        out.write(cons);

        if (nextIdx < n) {
          final next = runes[nextIdx];
          if (next == 0x094D) {
            i = nextIdx;
            continue;
          }
          final matra = _matras[next];
          if (matra != null) {
            out.write(matra);
            i = nextIdx;
            continue;
          }
          if (next == 0x0902 || next == 0x0901) {
            out.write('an');
            i = nextIdx;
            continue;
          }
          // Ohala schwa syncope: drop medial schwa when followed by another
          // consonant that itself carries a matra/vowel.
          final isMedialDrop = i > 0 &&
              nextIdx + 1 < n &&
              _consonants.containsKey(next) &&
              (_matras.containsKey(runes[nextIdx + 1]) ||
                  runes[nextIdx + 1] == 0x0902 ||
                  runes[nextIdx + 1] == 0x0901) &&
              !(n == 2);
          if (!isMedialDrop) {
            out.write('a');
          }
        }
        // Final inherent schwa dropped by default in spoken Hindi/Hinglish.
        continue;
      }

      // Digits 0-9
      if (r >= 0x0966 && r <= 0x096F) {
        out.write(r - 0x0966);
        continue;
      }
      out.writeCharCode(r);
    }
    return out.toString();
  }
}
