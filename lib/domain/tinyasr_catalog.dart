import 'language_pack.dart';

/// Official TinyASR modular pack catalog sourced from `dkaraush/tinyasr` README
/// and `TelegramMessenger/TinyASR` model card (December 2026, Apache-2.0).
class TinyAsrCatalog {
  TinyAsrCatalog._();

  static const double tinylidSizeMiB = 4.0;
  static const double tinyparSizeMiB = 0.7;
  static const double sileroVadSizeMiB = 1.8;

  static const String sileroVadFileName = 'silero_vad.onnx';
  static const String sileroVadUrl =
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/silero_vad.onnx.gz';
  static const String tinyparFileName = 'tinypar.tpar';
  static const String tinyparUrl =
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/tinypar.tpar.gz';
  static const String tinylidFileName = 'tinylid.bin';
  static const String tinylidUrl =
      'https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/tinylid.bin.gz';


  static const List<LanguagePack> packs = [
    LanguagePack(
      id: 'vani-en-hi-te-roman',
      fileName: 'vani-en-hi-te-roman.tzf.gz',
      sizeMiB: 32.9,
      customUrl:
          'https://huggingface.co/Hithere07/vani-tinyasr-en-hi-te-roman/resolve/main/vani-en-hi-te-roman.tzf.gz',
      languages: [
        SupportedLanguage(
          code: 'hi-Latn',
          engineCode: 'en',
          name: 'Hinglish',
          nativeName: 'Roman Hindi + EN',
          packId: 'vani-en-hi-te-roman',
          region: LanguageRegion.southAsian,
          samplePhrase:
              'Bhai kal meeting 5 PM confirm kar dena, main time pe aa jaunga.',
        ),
        SupportedLanguage(
          code: 'te-Latn',
          engineCode: 'en',
          name: 'Tenglish',
          nativeName: 'Roman Telugu + EN',
          packId: 'vani-en-hi-te-roman',
          region: LanguageRegion.southAsian,
          samplePhrase:
              'Nenu office ki veltunna, ten minutes lo call chesta.',
        ),
      ],
    ),
    LanguagePack(
      id: 'en-ru-uk',
      fileName: 'en-ru-uk.tzf.gz',
      sizeMiB: 31.9,
      isPreloaded: true,
      languages: [
        SupportedLanguage(
          code: 'en',
          name: 'English',
          nativeName: 'English',
          packId: 'en-ru-uk',
          region: LanguageRegion.european,
          samplePhrase:
              'Hello! VoiceType runs completely offline on my phone using Telegram TinyASR.',
          benchmark: BenchmarkScore(
            fleursWer: 7.8,
            fleursCer: 3.4,
            cv17Wer: 13.5,
            cv17Cer: 6.6,
            mlKitFleursWer: 11.6,
            appleSpeechFleursWer: 7.4,
            appleDictFleursWer: 12.1,
          ),
        ),
        SupportedLanguage(
          code: 'ru',
          name: 'Russian',
          nativeName: 'Русский',
          packId: 'en-ru-uk',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase:
              'Привет! Распознавание речи работает полностью офлайн прямо на устройстве.',
          benchmark: BenchmarkScore(
            fleursWer: 5.1,
            fleursCer: 1.4,
            cv17Wer: 7.6,
            cv17Cer: 2.1,
            mlKitFleursWer: 11.6,
            appleDictFleursWer: 10.8,
          ),
        ),
        SupportedLanguage(
          code: 'uk',
          name: 'Ukrainian',
          nativeName: 'Українська',
          packId: 'en-ru-uk',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase:
              'Привіт! Голосовий ввід працює без інтернету та зберігає приватність.',
          benchmark: BenchmarkScore(
            fleursWer: 6.5,
            fleursCer: 1.8,
            cv17Wer: 8.6,
            cv17Cer: 2.0,
            appleDictFleursWer: 12.9,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'hi-mr-ur',
      fileName: 'hi-mr-ur.tzf.gz',
      sizeMiB: 30.4,
      languages: [
        SupportedLanguage(
          code: 'hi',
          name: 'Hindi',
          nativeName: 'हिन्दी',
          packId: 'hi-mr-ur',
          region: LanguageRegion.southAsian,
          samplePhrase:
              'नमस्ते! यह ऐप बिना इंटरनेट के मेरी आवाज़ को सीधे टेक्स्ट में बदल देता है।',
          benchmark: BenchmarkScore(
            fleursWer: 10.4,
            fleursCer: 3.9,
            cv17Wer: 10.8,
            cv17Cer: 4.1,
            mlKitFleursWer: 26.5,
            appleSpeechFleursWer: 26.1,
            appleDictFleursWer: 30.9,
          ),
        ),
        SupportedLanguage(
          code: 'ur',
          name: 'Urdu',
          nativeName: 'اردو',
          packId: 'hi-mr-ur',
          region: LanguageRegion.southAsian,
          isRtl: true,
          samplePhrase:
              'السلام علیکم! یہ آف لائن وائس ٹائپنگ ماڈل انٹرنیٹ کے بغیر کام کرتا ہے۔',
          benchmark: BenchmarkScore(
            fleursWer: 13.1,
            fleursCer: 4.6,
            cv17Wer: 13.3,
            cv17Cer: 4.9,
            appleSpeechFleursWer: 92.1,
          ),
        ),
        SupportedLanguage(
          code: 'mr',
          name: 'Marathi',
          nativeName: 'मराठी',
          packId: 'hi-mr-ur',
          region: LanguageRegion.southAsian,
          samplePhrase:
              'नमस्कार! माझा आवाज थेट ऑफलाइन मजकुरात रूपांतरित होत आहे.',
          benchmark: BenchmarkScore(
            fleursWer: 18.2,
            fleursCer: 5.5,
            cv17Wer: 18.1,
            cv17Cer: 4.0,
            appleSpeechFleursWer: 38.1,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'en-es-it-pt',
      fileName: 'en-es-it-pt.tzf.gz',
      sizeMiB: 30.7,
      languages: [
        SupportedLanguage(
          code: 'es',
          name: 'Spanish',
          nativeName: 'Español',
          packId: 'en-es-it-pt',
          region: LanguageRegion.european,
          samplePhrase:
              'Hola, estoy probando el dictado sin conexión en cualquier aplicación.',
          benchmark: BenchmarkScore(
            fleursWer: 5.7,
            fleursCer: 2.0,
            cv17Wer: 8.9,
            cv17Cer: 3.3,
            mlKitFleursWer: 7.4,
            appleSpeechFleursWer: 4.9,
            appleDictFleursWer: 7.6,
          ),
        ),
        SupportedLanguage(
          code: 'pt',
          name: 'Portuguese',
          nativeName: 'Português',
          packId: 'en-es-it-pt',
          region: LanguageRegion.european,
          samplePhrase:
              'Olá! Este botão flutuante transcreve minha voz diretamente sem internet.',
          benchmark: BenchmarkScore(
            fleursWer: 6.5,
            fleursCer: 2.2,
            cv17Wer: 9.1,
            cv17Cer: 3.5,
            mlKitFleursWer: 9.4,
            appleSpeechFleursWer: 4.8,
            appleDictFleursWer: 8.0,
          ),
        ),
        SupportedLanguage(
          code: 'it',
          name: 'Italian',
          nativeName: 'Italiano',
          packId: 'en-es-it-pt',
          region: LanguageRegion.european,
          samplePhrase:
              'Ciao! Il riconoscimento vocale funziona offline sul mio telefono.',
          benchmark: BenchmarkScore(
            fleursWer: 4.9,
            fleursCer: 1.3,
            cv17Wer: 7.5,
            cv17Cer: 2.3,
            mlKitFleursWer: 7.3,
            appleSpeechFleursWer: 4.2,
            appleDictFleursWer: 6.1,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'zh',
      fileName: 'zh.tzf.gz',
      sizeMiB: 35.5,
      languages: [
        SupportedLanguage(
          code: 'zh-Hans',
          usesSpaces: false,
          name: 'Chinese (Simplified)',
          nativeName: '简体中文',
          packId: 'zh',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: '你好！这个离线语音输入模型只有三十五兆，识别速度非常快。',
          benchmark: BenchmarkScore(
            fleursWer: 10.0,
            cv17Wer: 13.1,
            mlKitFleursWer: 20.2,
            appleSpeechFleursWer: 9.2,
            appleDictFleursWer: 11.7,
          ),
        ),
        SupportedLanguage(
          code: 'zh-Hant',
          usesSpaces: false,
          name: 'Chinese (Traditional)',
          nativeName: '繁體中文',
          packId: 'zh',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: '你好！這個離線語音辨識模型可以在手機上直接輸入文字。',
          benchmark: BenchmarkScore(fleursWer: 9.0),
        ),
      ],
    ),
    LanguagePack(
      id: 'ar',
      fileName: 'ar.tzf.gz',
      sizeMiB: 29.8,
      languages: [
        SupportedLanguage(
          code: 'ar',
          name: 'Arabic',
          nativeName: 'العربية',
          packId: 'ar',
          region: LanguageRegion.middleEastAfrica,
          isRtl: true,
          samplePhrase:
              'مرحباً! يعمل تحويل الصوت إلى نص دون اتصال بالإنترنت وبسرعة عالية.',
          benchmark: BenchmarkScore(
            fleursWer: 5.0,
            fleursCer: 2.0,
            cv17Wer: 6.2,
            cv17Cer: 1.8,
            appleDictFleursWer: 19.1,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'fr-de',
      fileName: 'fr-de.tzf.gz',
      sizeMiB: 30.8,
      languages: [
        SupportedLanguage(
          code: 'fr',
          name: 'French',
          nativeName: 'Français',
          packId: 'fr-de',
          region: LanguageRegion.european,
          samplePhrase:
              'Bonjour ! La dictée vocale fonctionne hors ligne avec une excellente précision.',
          benchmark: BenchmarkScore(
            fleursWer: 8.8,
            fleursCer: 3.0,
            cv17Wer: 13.6,
            cv17Cer: 5.0,
            mlKitFleursWer: 19.2,
            appleSpeechFleursWer: 7.1,
            appleDictFleursWer: 16.3,
          ),
        ),
        SupportedLanguage(
          code: 'de',
          name: 'German',
          nativeName: 'Deutsch',
          packId: 'fr-de',
          region: LanguageRegion.european,
          samplePhrase:
              'Hallo! Die Spracherkennung läuft komplett lokal und ohne Cloud.',
          benchmark: BenchmarkScore(
            fleursWer: 7.7,
            fleursCer: 2.1,
            cv17Wer: 9.4,
            cv17Cer: 2.9,
            mlKitFleursWer: 13.6,
            appleSpeechFleursWer: 6.8,
            appleDictFleursWer: 13.7,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'bn',
      fileName: 'bn.tzf.gz',
      sizeMiB: 34.2,
      languages: [
        SupportedLanguage(
          code: 'bn',
          name: 'Bengali',
          nativeName: 'বাংলা',
          packId: 'bn',
          region: LanguageRegion.southAsian,
          samplePhrase:
              'নমস্কার! ইন্টারনেট ছাড়াই আমার কথা সরাসরি টেক্সট হয়ে যাচ্ছে।',
          benchmark: BenchmarkScore(
            fleursWer: 14.4,
            fleursCer: 4.6,
            cv17Wer: 9.9,
            cv17Cer: 2.6,
            appleSpeechFleursWer: 71.4,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'id-ms',
      fileName: 'id-ms.tzf.gz',
      sizeMiB: 29.9,
      languages: [
        SupportedLanguage(
          code: 'id',
          name: 'Indonesian',
          nativeName: 'Bahasa Indonesia',
          packId: 'id-ms',
          region: LanguageRegion.eastSeAsian,
          samplePhrase:
              'Halo! Pengenalan suara ini berjalan offline langsung di ponsel saya.',
          benchmark: BenchmarkScore(
            fleursWer: 5.9,
            fleursCer: 1.9,
            cv17Wer: 6.3,
            cv17Cer: 2.3,
            mlKitFleursWer: 10.2,
            appleDictFleursWer: 7.5,
          ),
        ),
        SupportedLanguage(
          code: 'ms',
          name: 'Malay',
          nativeName: 'Bahasa Melayu',
          packId: 'id-ms',
          region: LanguageRegion.eastSeAsian,
          samplePhrase:
              'Hai! Aplikasi ini menukar suara ke teks tanpa sambungan internet.',
          benchmark: BenchmarkScore(
            fleursWer: 8.5,
            fleursCer: 2.5,
            cv17Wer: 4.9,
            cv17Cer: 1.4,
            appleDictFleursWer: 13.7,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'ja',
      fileName: 'ja.tzf.gz',
      sizeMiB: 37.0,
      languages: [
        SupportedLanguage(
          code: 'ja',
          usesSpaces: false,
          name: 'Japanese (Kanji + Kana)',
          nativeName: '日本語',
          packId: 'ja',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'こんにちは！オフラインで高速に音声入力ができます。',
          benchmark: BenchmarkScore(
            fleursWer: 7.7,
            cv17Wer: 15.1,
            mlKitFleursWer: 11.9,
            appleSpeechFleursWer: 6.2,
            appleDictFleursWer: 9.5,
          ),
        ),
        SupportedLanguage(
          code: 'ja-Hira',
          usesSpaces: false,
          name: 'Japanese (Hiragana)',
          nativeName: 'にほんご（ひらがな）',
          packId: 'ja',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'こんにちは、おふらいんでおんせいにゅうりょくができます。',
          benchmark: BenchmarkScore(fleursWer: 5.4, cv17Wer: 16.4),
        ),
        SupportedLanguage(
          code: 'ja-Kana',
          usesSpaces: false,
          name: 'Japanese (Katakana)',
          nativeName: 'ニホンゴ（カタカナ）',
          packId: 'ja',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'コンニチハ、オフラインデオンセイニュウリョクガデキマス。',
          benchmark: BenchmarkScore(fleursWer: 5.4, cv17Wer: 16.3),
        ),
      ],
    ),
    LanguagePack(
      id: 'ta-te-kn-ml',
      fileName: 'ta-te-kn-ml.tzf.gz',
      sizeMiB: 37.0,
      languages: [
        SupportedLanguage(
          code: 'te',
          name: 'Telugu',
          nativeName: 'తెలుగు',
          packId: 'ta-te-kn-ml',
          region: LanguageRegion.southAsian,
          samplePhrase: 'నమస్కారం! ఈ ఆఫ్‌లైన్ వాయిస్ టైపింగ్ యాప్ చాలా వేగంగా పని చేస్తుంది.',
          benchmark: BenchmarkScore(
            fleursWer: 21.2,
            fleursCer: 5.9,
            cv17Wer: 36.3,
            cv17Cer: 7.7,
            appleSpeechFleursWer: 61.1,
          ),
        ),
        SupportedLanguage(
          code: 'ta',
          name: 'Tamil',
          nativeName: 'தமிழ்',
          packId: 'ta-te-kn-ml',
          region: LanguageRegion.southAsian,
          samplePhrase: 'வணக்கம்! இணையம் இல்லாமல் குரல் தட்டச்சு செய்கிறேன்.',
          benchmark: BenchmarkScore(
            fleursWer: 25.0,
            fleursCer: 8.2,
            cv17Wer: 28.6,
            cv17Cer: 4.8,
            appleSpeechFleursWer: 85.9,
          ),
        ),
        SupportedLanguage(
          code: 'kn',
          name: 'Kannada',
          nativeName: 'ಕನ್ನಡ',
          packId: 'ta-te-kn-ml',
          region: LanguageRegion.southAsian,
          samplePhrase: 'ನಮಸ್ಕಾರ! ಈ ಆಫ್‌ಲೈನ್ ಧ್ವನಿ ಟೈಪಿಂಗ್ ತುಂಬಾ ಚೆನ್ನಾಗಿದೆ.',
          benchmark: BenchmarkScore(
            fleursWer: 19.0,
            fleursCer: 6.1,
            appleSpeechFleursWer: 37.7,
          ),
        ),
        SupportedLanguage(
          code: 'ml',
          name: 'Malayalam',
          nativeName: 'മലയാളം',
          packId: 'ta-te-kn-ml',
          region: LanguageRegion.southAsian,
          samplePhrase: 'നമസ്കാരം! ഇന്റർനെറ്റ് ഇല്ലാതെ ശബ്ദം ടെക്സ്റ്റായി മാറുന്നു.',
          benchmark: BenchmarkScore(
            fleursWer: 18.7,
            fleursCer: 5.7,
            cv17Wer: 33.6,
            cv17Cer: 7.1,
            appleSpeechFleursWer: 83.0,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'tr-az',
      fileName: 'tr-az.tzf.gz',
      sizeMiB: 29.9,
      languages: [
        SupportedLanguage(
          code: 'tr',
          name: 'Turkish',
          nativeName: 'Türkçe',
          packId: 'tr-az',
          region: LanguageRegion.middleEastAfrica,
          samplePhrase:
              'Merhaba! Sesli yazma tamamen çevrimdışı olarak cihazımda çalışıyor.',
          benchmark: BenchmarkScore(
            fleursWer: 7.5,
            fleursCer: 2.1,
            cv17Wer: 7.9,
            cv17Cer: 2.0,
            mlKitFleursWer: 10.8,
            appleDictFleursWer: 12.7,
          ),
        ),
        SupportedLanguage(
          code: 'az',
          name: 'Azerbaijani',
          nativeName: 'Azərbaycanca',
          packId: 'tr-az',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Salam! Səsdən mətnə çevirmə internetsiz işləyir.',
          benchmark: BenchmarkScore(
            fleursWer: 10.6,
            fleursCer: 3.1,
            cv17Wer: 10.7,
            cv17Cer: 2.0,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'yue',
      fileName: 'yue.tzf.gz',
      sizeMiB: 37.9,
      languages: [
        SupportedLanguage(
          code: 'yue',
          usesSpaces: false,
          name: 'Cantonese',
          nativeName: '廣東話',
          packId: 'yue',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: '你好！呢個離線語音轉文字模型非常快。',
          benchmark: BenchmarkScore(
            fleursWer: 11.1,
            cv17Wer: 6.8,
            appleSpeechFleursWer: 8.8,
            appleDictFleursWer: 10.1,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'vi',
      fileName: 'vi.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'vi',
          name: 'Vietnamese',
          nativeName: 'Tiếng Việt',
          packId: 'vi',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'Xin chào! Ứng dụng chuyển giọng nói thành văn bản ngoại tuyến.',
          benchmark: BenchmarkScore(
            fleursWer: 6.8,
            fleursCer: 4.0,
            cv17Wer: 6.2,
            cv17Cer: 2.9,
            mlKitFleursWer: 9.9,
            appleDictFleursWer: 10.8,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'ko',
      fileName: 'ko.tzf.gz',
      sizeMiB: 36.0,
      languages: [
        SupportedLanguage(
          code: 'ko',
          name: 'Korean',
          nativeName: '한국어',
          packId: 'ko',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: '안녕하세요! 오프라인 음성 인식이 빠르고 정확하게 작동합니다.',
          benchmark: BenchmarkScore(
            fleursWer: 5.5,
            cv17Wer: 5.1,
            mlKitFleursWer: 8.2,
            appleSpeechFleursWer: 5.3,
            appleDictFleursWer: 8.5,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'fa',
      fileName: 'fa.tzf.gz',
      sizeMiB: 34.2,
      languages: [
        SupportedLanguage(
          code: 'fa',
          name: 'Persian',
          nativeName: 'فارسی',
          packId: 'fa',
          region: LanguageRegion.middleEastAfrica,
          isRtl: true,
          samplePhrase:
              'سلام! تبدیل گفتار به متن بدون نیاز به اینترنت روی گوشی اجرا می‌شود.',
          benchmark: BenchmarkScore(
            fleursWer: 5.5,
            fleursCer: 1.9,
            cv17Wer: 11.7,
            cv17Cer: 3.1,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'gu-bn-pa-si-or-as',
      fileName: 'gu-bn-pa-si-or-as.tzf.gz',
      sizeMiB: 36.5,
      languages: [
        SupportedLanguage(
          code: 'pa',
          name: 'Punjabi',
          nativeName: 'ਪੰਜਾਬੀ',
          packId: 'gu-bn-pa-si-or-as',
          region: LanguageRegion.southAsian,
          samplePhrase: 'ਸਤ ਸ੍ਰੀ ਅਕਾਲ! ਇਹ ਐਪ ਬਿਨਾਂ ਇੰਟਰਨੈੱਟ ਦੇ ਲਿਖਦੀ ਹੈ।',
          benchmark: BenchmarkScore(
            fleursWer: 16.6,
            fleursCer: 6.9,
            cv17Wer: 17.0,
            cv17Cer: 5.8,
            appleSpeechFleursWer: 61.6,
          ),
        ),
        SupportedLanguage(
          code: 'si',
          name: 'Sinhala',
          nativeName: 'සිංහල',
          packId: 'gu-bn-pa-si-or-as',
          region: LanguageRegion.southAsian,
          samplePhrase: 'ආයුබෝවන්! අන්තර්ජාලය නැතිව හඬ පෙළ බවට පත් වේ.',
        ),
        SupportedLanguage(
          code: 'gu',
          name: 'Gujarati',
          nativeName: 'ગુજરાતી',
          packId: 'gu-bn-pa-si-or-as',
          region: LanguageRegion.southAsian,
          samplePhrase: 'નમસ્તે! આ ઑફલાઇન વૉઇસ ટાઇપિંગ ખૂબ ઝડપી છે.',
          benchmark: BenchmarkScore(
            fleursWer: 17.6,
            fleursCer: 5.0,
            appleSpeechFleursWer: 44.7,
          ),
        ),
        SupportedLanguage(
          code: 'or',
          name: 'Odia',
          nativeName: 'ଓଡ଼ିଆ',
          packId: 'gu-bn-pa-si-or-as',
          region: LanguageRegion.southAsian,
          samplePhrase: 'ନମସ୍କାର! ଏହା ଇଣ୍ଟରନେଟ ବିନା କଥାକୁ ଲେଖାରେ ବଦଳାଏ।',
          benchmark: BenchmarkScore(
            fleursWer: 19.7,
            fleursCer: 4.7,
            cv17Wer: 24.4,
            cv17Cer: 4.5,
            appleSpeechFleursWer: 50.6,
          ),
        ),
        SupportedLanguage(
          code: 'as',
          name: 'Assamese',
          nativeName: 'অসমীয়া',
          packId: 'gu-bn-pa-si-or-as',
          region: LanguageRegion.southAsian,
          samplePhrase: 'নমস্কাৰ! এই এপটো ইণ্টাৰনেট নোহোৱাকৈ কাম কৰে।',
          benchmark: BenchmarkScore(
            fleursWer: 19.5,
            fleursCer: 5.4,
            cv17Wer: 16.5,
            cv17Cer: 4.6,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'th-lo',
      fileName: 'th-lo.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'th',
          usesSpaces: false,
          name: 'Thai',
          nativeName: 'ไทย',
          packId: 'th-lo',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'สวัสดีครับ ระบบพิมพ์ด้วยเสียงออฟไลน์ทำงานได้รวดเร็วมาก',
          benchmark: BenchmarkScore(
            fleursWer: 8.7,
            cv17Wer: 4.7,
            mlKitFleursWer: 8.9,
            appleDictFleursWer: 8.3,
          ),
        ),
        SupportedLanguage(
          code: 'lo',
          usesSpaces: false,
          name: 'Lao',
          nativeName: 'ລາວ',
          packId: 'th-lo',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'ສະບາຍດີ ລະບົບແປງສຽງເປັນຂໍ້ຄວາມອອບໄລນ໌.',
          benchmark: BenchmarkScore(fleursWer: 15.0, cv17Wer: 5.6),
        ),
      ],
    ),
    LanguagePack(
      id: 'am',
      fileName: 'am.tzf.gz',
      sizeMiB: 35.0,
      languages: [
        SupportedLanguage(
          code: 'am',
          name: 'Amharic',
          nativeName: 'አማርኛ',
          packId: 'am',
          region: LanguageRegion.middleEastAfrica,
          samplePhrase: 'ሰላም! ድምፅን ወደ ጽሁፍ መቀየሪያው ያለ ኢንተርኔት ይሰራል።',
          benchmark: BenchmarkScore(
            fleursWer: 17.8,
            fleursCer: 5.0,
            cv17Wer: 26.8,
            cv17Cer: 10.0,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'my',
      fileName: 'my.tzf.gz',
      sizeMiB: 34.2,
      languages: [
        SupportedLanguage(
          code: 'my',
          usesSpaces: false,
          name: 'Burmese',
          nativeName: 'မြန်မာ',
          packId: 'my',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'မင်္ဂလာပါ! အင်တာနက်မလိုဘဲ အသံကို စာအဖြစ်ပြောင်းပေးပါတယ်။',
          benchmark: BenchmarkScore(fleursWer: 6.8),
        ),
      ],
    ),
    LanguagePack(
      id: 'pl-cs-sk',
      fileName: 'pl-cs-sk.tzf.gz',
      sizeMiB: 30.3,
      languages: [
        SupportedLanguage(
          code: 'pl',
          name: 'Polish',
          nativeName: 'Polski',
          packId: 'pl-cs-sk',
          region: LanguageRegion.european,
          samplePhrase: 'Cześć! Rozpoznawanie mowy działa całkowicie offline.',
          benchmark: BenchmarkScore(
            fleursWer: 7.0,
            fleursCer: 2.2,
            cv17Wer: 6.0,
            cv17Cer: 1.6,
            mlKitFleursWer: 11.9,
            appleDictFleursWer: 12.8,
          ),
        ),
        SupportedLanguage(
          code: 'cs',
          name: 'Czech',
          nativeName: 'Čeština',
          packId: 'pl-cs-sk',
          region: LanguageRegion.european,
          samplePhrase: 'Ahoj! Přepis hlasu funguje bez připojení k internetu.',
          benchmark: BenchmarkScore(
            fleursWer: 7.5,
            fleursCer: 2.3,
            cv17Wer: 5.3,
            cv17Cer: 1.4,
            appleDictFleursWer: 15.0,
          ),
        ),
        SupportedLanguage(
          code: 'sk',
          name: 'Slovak',
          nativeName: 'Slovenčina',
          packId: 'pl-cs-sk',
          region: LanguageRegion.european,
          samplePhrase: 'Ahoj! Hlasové diktovanie beží priamo v mojom telefóne.',
          benchmark: BenchmarkScore(
            fleursWer: 5.6,
            fleursCer: 2.0,
            appleDictFleursWer: 11.9,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'uz',
      fileName: 'uz.tzf.gz',
      sizeMiB: 32.6,
      languages: [
        SupportedLanguage(
          code: 'uz-Latn',
          name: 'Uzbek (Latin)',
          nativeName: 'Oʻzbekcha',
          packId: 'uz',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Salom! Ovozdan matnga oʻtkazish internetsiz ishlaydi.',
          benchmark: BenchmarkScore(
            fleursWer: 10.1,
            fleursCer: 2.4,
            cv17Wer: 6.6,
            cv17Cer: 1.5,
          ),
        ),
        SupportedLanguage(
          code: 'uz-Mixed',
          name: 'Uzbek (Mixed)',
          nativeName: 'Oʻzbekcha (Mixed)',
          packId: 'uz',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Salom, bu офлайн ovozli kiritish sinovi.',
          benchmark: BenchmarkScore(fleursWer: 9.7, cv17Wer: 6.8),
        ),
        SupportedLanguage(
          code: 'uz-Cyrl',
          name: 'Uzbek (Cyrillic)',
          nativeName: 'Ўзбекча',
          packId: 'uz',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Салом! Овоздан матнга ўтказиш интернетсиз ишлайди.',
          benchmark: BenchmarkScore(fleursWer: 10.0, cv17Wer: 6.9),
        ),
      ],
    ),
    LanguagePack(
      id: 'ro-sq',
      fileName: 'ro-sq.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'ro',
          name: 'Romanian',
          nativeName: 'Română',
          packId: 'ro-sq',
          region: LanguageRegion.european,
          samplePhrase: 'Salut! Transcrierea vocală funcționează complet offline.',
          benchmark: BenchmarkScore(
            fleursWer: 10.9,
            fleursCer: 3.8,
            cv17Wer: 9.7,
            cv17Cer: 2.6,
            appleDictFleursWer: 17.8,
          ),
        ),
        SupportedLanguage(
          code: 'sq',
          name: 'Albanian',
          nativeName: 'Shqip',
          packId: 'ro-sq',
          region: LanguageRegion.european,
          samplePhrase: 'Përshëndetje! Shkrimi me zë punon pa internet.',
          benchmark: BenchmarkScore(cv17Wer: 12.8, cv17Cer: 3.2),
        ),
      ],
    ),
    LanguagePack(
      id: 'nl-sv-no-da-is-af',
      fileName: 'nl-sv-no-da-is-af.tzf.gz',
      sizeMiB: 36.5,
      languages: [
        SupportedLanguage(
          code: 'nl',
          name: 'Dutch',
          nativeName: 'Nederlands',
          packId: 'nl-sv-no-da-is-af',
          region: LanguageRegion.european,
          samplePhrase: 'Hallo! Spraakherkenning werkt volledig offline op mijn telefoon.',
          benchmark: BenchmarkScore(
            fleursWer: 11.3,
            fleursCer: 3.6,
            cv17Wer: 7.2,
            cv17Cer: 2.6,
            mlKitFleursWer: 14.6,
            appleDictFleursWer: 16.9,
          ),
        ),
        SupportedLanguage(
          code: 'af',
          name: 'Afrikaans',
          nativeName: 'Afrikaans',
          packId: 'nl-sv-no-da-is-af',
          region: LanguageRegion.middleEastAfrica,
          samplePhrase: 'Hallo! Hierdie spraakmodel werk sonder internet.',
          benchmark: BenchmarkScore(
            fleursWer: 18.8,
            fleursCer: 8.1,
            cv17Wer: 14.5,
            cv17Cer: 4.3,
          ),
        ),
        SupportedLanguage(
          code: 'sv',
          name: 'Swedish',
          nativeName: 'Svenska',
          packId: 'nl-sv-no-da-is-af',
          region: LanguageRegion.european,
          samplePhrase: 'Hej! Röstdiktering körs helt lokalt utan molnet.',
          benchmark: BenchmarkScore(
            fleursWer: 14.5,
            fleursCer: 4.5,
            cv17Wer: 12.4,
            cv17Cer: 5.1,
            mlKitFleursWer: 18.5,
            appleDictFleursWer: 17.7,
          ),
        ),
        SupportedLanguage(
          code: 'da',
          name: 'Danish',
          nativeName: 'Dansk',
          packId: 'nl-sv-no-da-is-af',
          region: LanguageRegion.european,
          samplePhrase: 'Hej! Talegenkendelse virker helt offline på min enhed.',
          benchmark: BenchmarkScore(
            fleursWer: 16.8,
            fleursCer: 8.2,
            cv17Wer: 10.9,
            cv17Cer: 3.9,
            mlKitFleursWer: 24.9,
            appleDictFleursWer: 17.7,
          ),
        ),
        SupportedLanguage(
          code: 'nb',
          name: 'Norwegian (Bokmål)',
          nativeName: 'Norsk Bokmål',
          packId: 'nl-sv-no-da-is-af',
          region: LanguageRegion.european,
          samplePhrase: 'Hei! Offline talegjenkjenning fungerer kjempebra.',
          benchmark: BenchmarkScore(
            fleursWer: 9.5,
            fleursCer: 4.2,
            cv17Wer: 20.4,
            cv17Cer: 10.3,
            mlKitFleursWer: 8.9,
            appleDictFleursWer: 13.3,
          ),
        ),
        SupportedLanguage(
          code: 'nn',
          name: 'Norwegian (Nynorsk)',
          nativeName: 'Norsk Nynorsk',
          packId: 'nl-sv-no-da-is-af',
          region: LanguageRegion.european,
          samplePhrase: 'Hei! Dette fungerer utan internett på mobilen.',
          benchmark: BenchmarkScore(cv17Wer: 27.2),
        ),
        SupportedLanguage(
          code: 'is',
          name: 'Icelandic',
          nativeName: 'Íslenska',
          packId: 'nl-sv-no-da-is-af',
          region: LanguageRegion.european,
          samplePhrase: 'Halló! Talgreiningin keyrir án nets á símanum.',
          benchmark: BenchmarkScore(
            fleursWer: 10.8,
            fleursCer: 4.3,
            cv17Wer: 13.6,
            cv17Cer: 3.1,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'en-km',
      fileName: 'en-km.tzf.gz',
      sizeMiB: 28.7,
      languages: [
        SupportedLanguage(
          code: 'km',
          usesSpaces: false,
          name: 'Khmer',
          nativeName: 'ខ្មែរ',
          packId: 'en-km',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'សួស្តី! ការបំប្លែងសំឡេងជាអក្សរដំណើរការដោយគ្មានអ៊ីនធឺណិត។',
          benchmark: BenchmarkScore(fleursWer: 8.6),
        ),
      ],
    ),
    LanguagePack(
      id: 'kk-ky',
      fileName: 'kk-ky.tzf.gz',
      sizeMiB: 36.0,
      languages: [
        SupportedLanguage(
          code: 'kk',
          name: 'Kazakh',
          nativeName: 'Қазақша',
          packId: 'kk-ky',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Сәлем! Дауысты мәтінге айналдыру интернетсіз жұмыс істейді.',
          benchmark: BenchmarkScore(
            fleursWer: 7.9,
            fleursCer: 2.4,
            cv17Wer: 19.7,
            cv17Cer: 10.0,
          ),
        ),
        SupportedLanguage(
          code: 'ky',
          name: 'Kyrgyz',
          nativeName: 'Кыргызча',
          packId: 'kk-ky',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Салам! Үндү текстке айландыруу интернетсиз иштейт.',
          benchmark: BenchmarkScore(
            fleursWer: 10.4,
            fleursCer: 4.3,
            cv17Wer: 12.6,
            cv17Cer: 8.2,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'ku',
      fileName: 'ku.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'ku-Kurmanji',
          name: 'Kurdish (Kurmanji)',
          nativeName: 'Kurmancî',
          packId: 'ku',
          region: LanguageRegion.middleEastAfrica,
          samplePhrase: 'Silav! Nivîsandina bi deng bê înternet dixebite.',
          benchmark: BenchmarkScore(
            fleursWer: 34.8,
            fleursCer: 14.9,
            cv17Wer: 11.5,
            cv17Cer: 2.9,
          ),
        ),
        SupportedLanguage(
          code: 'ku-Sorani',
          name: 'Kurdish (Sorani)',
          nativeName: 'سۆرانی',
          packId: 'ku',
          region: LanguageRegion.middleEastAfrica,
          isRtl: true,
          samplePhrase: 'سڵاو! گۆڕینی دەنگ بۆ نووسین بە بێ ئینتەرنێت کاردەکات.',
          benchmark: BenchmarkScore(
            fleursWer: 27.8,
            fleursCer: 7.3,
            cv17Wer: 26.7,
            cv17Cer: 7.6,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'el',
      fileName: 'el.tzf.gz',
      sizeMiB: 34.2,
      languages: [
        SupportedLanguage(
          code: 'el',
          name: 'Greek',
          nativeName: 'Ελληνικά',
          packId: 'el',
          region: LanguageRegion.european,
          samplePhrase: 'Γεια σας! Η φωνητική πληκτρολόγηση λειτουργεί εκτός σύνδεσης.',
          benchmark: BenchmarkScore(
            fleursWer: 10.6,
            fleursCer: 5.2,
            cv17Wer: 9.2,
            cv17Cer: 2.6,
            appleDictFleursWer: 14.0,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'hu-fi-et',
      fileName: 'hu-fi-et.tzf.gz',
      sizeMiB: 36.0,
      languages: [
        SupportedLanguage(
          code: 'hu',
          name: 'Hungarian',
          nativeName: 'Magyar',
          packId: 'hu-fi-et',
          region: LanguageRegion.european,
          samplePhrase: 'Szia! A beszédfelismerés teljesen offline működik.',
          benchmark: BenchmarkScore(
            fleursWer: 13.6,
            fleursCer: 3.5,
            cv17Wer: 11.4,
            cv17Cer: 2.3,
            appleDictFleursWer: 21.8,
          ),
        ),
        SupportedLanguage(
          code: 'fi',
          name: 'Finnish',
          nativeName: 'Suomi',
          packId: 'hu-fi-et',
          region: LanguageRegion.european,
          samplePhrase: 'Hei! Puheentunnistus toimii kokonaan ilman verkkoa.',
          benchmark: BenchmarkScore(
            fleursWer: 9.1,
            fleursCer: 2.1,
            cv17Wer: 9.3,
            cv17Cer: 1.7,
          ),
        ),
        SupportedLanguage(
          code: 'et',
          name: 'Estonian',
          nativeName: 'Eesti',
          packId: 'hu-fi-et',
          region: LanguageRegion.european,
          samplePhrase: 'Tere! Kõnetuvastus töötab täiesti võrguühenduseta.',
          benchmark: BenchmarkScore(
            fleursWer: 9.7,
            fleursCer: 2.3,
            cv17Wer: 15.9,
            cv17Cer: 3.8,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'bg-sr-hr-bs-sl-mk',
      fileName: 'bg-sr-hr-bs-sl-mk.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'sr-Cyrl',
          name: 'Serbian (Cyrillic)',
          nativeName: 'Српски',
          packId: 'bg-sr-hr-bs-sl-mk',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Здраво! Препознавање говора ради без интернета.',
          benchmark: BenchmarkScore(
            fleursWer: 6.4,
            fleursCer: 2.0,
            cv17Wer: 5.3,
            cv17Cer: 2.2,
          ),
        ),
        SupportedLanguage(
          code: 'sr-Latn',
          name: 'Serbian (Latin)',
          nativeName: 'Srpski',
          packId: 'bg-sr-hr-bs-sl-mk',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Zdravo! Prepoznavanje govora radi potpuno oflajn.',
          benchmark: BenchmarkScore(fleursWer: 6.4),
        ),
        SupportedLanguage(
          code: 'bg',
          name: 'Bulgarian',
          nativeName: 'Български',
          packId: 'bg-sr-hr-bs-sl-mk',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Здравей! Разпознаването на реч работи офлайн.',
          benchmark: BenchmarkScore(
            fleursWer: 9.2,
            fleursCer: 2.9,
            cv17Wer: 9.7,
            cv17Cer: 2.4,
          ),
        ),
        SupportedLanguage(
          code: 'hr',
          name: 'Croatian',
          nativeName: 'Hrvatski',
          packId: 'bg-sr-hr-bs-sl-mk',
          region: LanguageRegion.european,
          samplePhrase: 'Bok! Glasovno tipkanje radi bez internetske veze.',
          benchmark: BenchmarkScore(
            fleursWer: 8.7,
            fleursCer: 2.8,
            appleDictFleursWer: 21.5,
          ),
        ),
        SupportedLanguage(
          code: 'sl',
          name: 'Slovenian',
          nativeName: 'Slovenščina',
          packId: 'bg-sr-hr-bs-sl-mk',
          region: LanguageRegion.european,
          samplePhrase: 'Živjo! Prepoznava govora deluje popolnoma brez povezave.',
          benchmark: BenchmarkScore(
            fleursWer: 10.3,
            fleursCer: 3.6,
            cv17Wer: 6.5,
            cv17Cer: 2.4,
          ),
        ),
        SupportedLanguage(
          code: 'bs',
          name: 'Bosnian',
          nativeName: 'Bosanski',
          packId: 'bg-sr-hr-bs-sl-mk',
          region: LanguageRegion.european,
          samplePhrase: 'Ćao! Pretvaranje govora u tekst radi offline.',
          benchmark: BenchmarkScore(fleursWer: 8.2, fleursCer: 2.5),
        ),
        SupportedLanguage(
          code: 'mk',
          name: 'Macedonian',
          nativeName: 'Македонски',
          packId: 'bg-sr-hr-bs-sl-mk',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Здраво! Препознавањето на говор работи без интернет.',
          benchmark: BenchmarkScore(
            fleursWer: 6.0,
            fleursCer: 2.1,
            cv17Wer: 5.1,
            cv17Cer: 1.1,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'tg',
      fileName: 'tg.tzf.gz',
      sizeMiB: 35.0,
      languages: [
        SupportedLanguage(
          code: 'tg',
          name: 'Tajik',
          nativeName: 'Тоҷикӣ',
          packId: 'tg',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Салом! Табдили овоз ба матн бе интернет кор мекунад.',
          benchmark: BenchmarkScore(
            fleursWer: 11.8,
            fleursCer: 5.2,
            cv17Wer: 7.1,
            cv17Cer: 3.5,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'he',
      fileName: 'he.tzf.gz',
      sizeMiB: 36.0,
      languages: [
        SupportedLanguage(
          code: 'he',
          name: 'Hebrew',
          nativeName: 'עברית',
          packId: 'he',
          region: LanguageRegion.middleEastAfrica,
          isRtl: true,
          samplePhrase: 'שלום! זיהוי הדיבור פועל לגמרי במצב לא מקוון.',
          benchmark: BenchmarkScore(
            fleursWer: 20.3,
            fleursCer: 9.5,
            cv17Wer: 16.9,
            cv17Cer: 5.5,
            appleDictFleursWer: 35.0,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'tk',
      fileName: 'tk.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'tk',
          name: 'Turkmen',
          nativeName: 'Türkmençe',
          packId: 'tk',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Salam! Sesden tekste öwürmek internetsiz işleýär.',
          benchmark: BenchmarkScore(cv17Wer: 14.9, cv17Cer: 3.4),
        ),
      ],
    ),
    LanguagePack(
      id: 'ka-hy',
      fileName: 'ka-hy.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'hy',
          name: 'Armenian',
          nativeName: 'Հայերեն',
          packId: 'ka-hy',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Բարև: Խոսքի ճանաչումը աշխատում է առանց ինտերնետի:',
          benchmark: BenchmarkScore(
            fleursWer: 13.5,
            fleursCer: 3.6,
            cv17Wer: 13.7,
            cv17Cer: 3.2,
          ),
        ),
        SupportedLanguage(
          code: 'ka',
          name: 'Georgian',
          nativeName: 'ქართული',
          packId: 'ka-hy',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'გამარჯობა! ხმის ტექსტად გადაქცევა ოფლაინში მუშაობს.',
          benchmark: BenchmarkScore(
            fleursWer: 13.2,
            fleursCer: 3.3,
            cv17Wer: 8.6,
            cv17Cer: 1.5,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'tt-ba',
      fileName: 'tt-ba.tzf.gz',
      sizeMiB: 36.0,
      languages: [
        SupportedLanguage(
          code: 'tt',
          name: 'Tatar',
          nativeName: 'Татарча',
          packId: 'tt-ba',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Сәлам! Тавышны текстка әйләндерү интернетсыз эшли.',
          benchmark: BenchmarkScore(cv17Wer: 6.5, cv17Cer: 3.0),
        ),
        SupportedLanguage(
          code: 'ba',
          name: 'Bashkir',
          nativeName: 'Башҡортса',
          packId: 'tt-ba',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Сәләм! Тауышты текстҡа әйләндереү офлайн эшләй.',
          benchmark: BenchmarkScore(cv17Wer: 6.3, cv17Cer: 2.2),
        ),
      ],
    ),
    LanguagePack(
      id: 'mn',
      fileName: 'mn.tzf.gz',
      sizeMiB: 35.0,
      languages: [
        SupportedLanguage(
          code: 'mn',
          name: 'Mongolian',
          nativeName: 'Монгол',
          packId: 'mn',
          region: LanguageRegion.eastSeAsian,
          samplePhrase: 'Сайн байна уу! Офлайн дуу таних систем ажиллаж байна.',
          benchmark: BenchmarkScore(fleursWer: 11.9, fleursCer: 4.5),
        ),
      ],
    ),
    LanguagePack(
      id: 'be',
      fileName: 'be.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'be',
          name: 'Belarusian',
          nativeName: 'Беларуская',
          packId: 'be',
          region: LanguageRegion.slavicCentralAsia,
          samplePhrase: 'Прывітанне! Распазнаванне маўлення працуе афлайн.',
          benchmark: BenchmarkScore(
            fleursWer: 10.6,
            fleursCer: 4.1,
            cv17Wer: 5.7,
            cv17Cer: 1.6,
          ),
        ),
      ],
    ),
    LanguagePack(
      id: 'lt-lv',
      fileName: 'lt-lv.tzf.gz',
      sizeMiB: 35.1,
      languages: [
        SupportedLanguage(
          code: 'lt',
          name: 'Lithuanian',
          nativeName: 'Lietuvių',
          packId: 'lt-lv',
          region: LanguageRegion.european,
          samplePhrase: 'Labas! Kalbos atpažinimas veikia visiškai neprisijungus.',
          benchmark: BenchmarkScore(
            fleursWer: 12.1,
            fleursCer: 5.6,
            cv17Wer: 7.6,
            cv17Cer: 1.5,
          ),
        ),
        SupportedLanguage(
          code: 'lv',
          name: 'Latvian',
          nativeName: 'Latviešu',
          packId: 'lt-lv',
          region: LanguageRegion.european,
          samplePhrase: 'Sveiki! Runas atpazīšana darbojas pilnībā bezsaistē.',
          benchmark: BenchmarkScore(
            fleursWer: 6.8,
            fleursCer: 1.9,
            cv17Wer: 6.2,
            cv17Cer: 2.0,
          ),
        ),
      ],
    ),
  ];

  static final List<SupportedLanguage> allLanguages = List.unmodifiable([
    for (final pack in packs) ...pack.languages,
  ]);

  static final Map<String, LanguagePack> _packsById = {
    for (final pack in packs) pack.id: pack,
  };

  static final Map<String, SupportedLanguage> _languagesByCode = {
    for (final lang in allLanguages) lang.code.toLowerCase(): lang,
  };

  static Set<String> get preloadedPackIds => {
        for (final pack in packs)
          if (pack.isPreloaded) pack.id,
      };

  static String get defaultLanguageCode => packs
      .firstWhere((p) => p.isPreloaded, orElse: () => packs.first)
      .languages
      .first
      .code;

  static LanguagePack? packByIdOrNull(String id) => _packsById[id];

  static LanguagePack packById(String id) {
    final pack = _packsById[id];
    if (pack == null) {
      throw ArgumentError.value(id, 'id', 'Unknown TinyASR pack ID');
    }
    return pack;
  }

  static SupportedLanguage? languageByCodeOrNull(String code) =>
      _languagesByCode[code.toLowerCase()];

  static SupportedLanguage languageByCode(String code) =>
      _languagesByCode[code.toLowerCase()] ?? allLanguages.first;

  static double get minPackSizeMiB =>
      packs.map((p) => p.sizeMiB).reduce((a, b) => a < b ? a : b);

  static double get maxPackSizeMiB =>
      packs.map((p) => p.sizeMiB).reduce((a, b) => a > b ? a : b);
}
