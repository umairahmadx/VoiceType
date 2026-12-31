package dev.voicetype.voicetype

/**
 * Zero-dependency offline Devanagari -> Hinglish (Roman Hindi) transliterator
 * used by [TinyAsrEngineManager] so Floating Mic & Voice Keyboard IME type
 * natural English-alphabet Hindi when the Hinglish toggle is enabled.
 */
object HinglishTransliterator {

    private val wordOverrides = mapOf(
        "है" to "hai", "हैं" to "hain", "हूँ" to "hoon", "हूं" to "hoon",
        "था" to "tha", "थी" to "thi", "थे" to "the",
        "नहीं" to "nahi", "नही" to "nahi", "ना" to "na",
        "क्या" to "kya", "क्यों" to "kyun", "कैसे" to "kaise",
        "कैसा" to "kaisa", "कैसी" to "kaisi", "कहाँ" to "kahan",
        "कहां" to "kahan", "कब" to "kab", "कौन" to "kaun",
        "मैं" to "main", "में" to "mein", "मेरा" to "mera",
        "मेरी" to "meri", "मेरे" to "mere", "मुझे" to "mujhe",
        "हम" to "hum", "हमारा" to "hamara", "हमारी" to "hamari",
        "हमारे" to "hamare", "हमें" to "humein", "आप" to "aap",
        "आपका" to "aapka", "आपकी" to "aapki", "आपके" to "aapke",
        "तुम" to "tum", "तुम्हारा" to "tumhara", "तू" to "tu",
        "यह" to "yeh", "ये" to "ye", "वह" to "woh", "वो" to "wo",
        "और" to "aur", "या" to "ya", "पर" to "par", "पे" to "pe",
        "से" to "se", "को" to "ko", "का" to "ka", "की" to "ki",
        "के" to "ke", "भी" to "bhi", "ही" to "hi", "तो" to "toh",
        "बहुत" to "bahut", "अच्छा" to "achha", "अच्छी" to "achhi",
        "अच्छे" to "achhe", "ठीक" to "theek", "नमस्ते" to "namaste",
        "शुक्रिया" to "shukriya", "हाँ" to "haan", "हां" to "haan",
        "भाई" to "bhai", "दोस्त" to "dost", "यार" to "yaar",
        "कल" to "kal", "आज" to "aaj", "अभी" to "abhi", "अब" to "ab",
        "फिर" to "phir", "थोड़ा" to "thoda", "ज्यादा" to "zyada",
        "ज़्यादा" to "zyada", "करना" to "karna", "करो" to "karo",
        "कर" to "kar", "रहा" to "raha", "रही" to "rahi", "रहे" to "rahe",
        "होगा" to "hoga", "होगी" to "hogi", "होंगे" to "honge",
        "गया" to "gaya", "गई" to "gayi", "गयी" to "gayi",
        "गए" to "gaye", "गये" to "gaye", "देना" to "dena", "लेना" to "lena",
        "आना" to "aana", "जाना" to "jana", "बोलना" to "bolna",
        "सुनो" to "suno", "देखो" to "dekho", "चलो" to "chalo",
        "चाहिए" to "chahiye", "सकता" to "sakta", "सकती" to "sakti",
        "सकते" to "sakte", "लिए" to "liye", "साथ" to "saath",
        "बाद" to "baad", "पहले" to "pehle", "पास" to "paas",
        "घर" to "ghar", "काम" to "kaam", "बात" to "baat",
        "समय" to "samay", "पैसा" to "paisa", "पानी" to "paani",
        "खाना" to "khaana", "चाय" to "chay", "बिना" to "bina",
    )

    private val consonants = mapOf(
        '\u0915' to "k", '\u0916' to "kh", '\u0917' to "g", '\u0918' to "gh",
        '\u0919' to "ng", '\u091A' to "ch", '\u091B' to "chh", '\u091C' to "j",
        '\u091D' to "jh", '\u091E' to "ny", '\u091F' to "t", '\u0920' to "th",
        '\u0921' to "d", '\u0922' to "dh", '\u0923' to "n", '\u0924' to "t",
        '\u0925' to "th", '\u0926' to "d", '\u0927' to "dh", '\u0928' to "n",
        '\u0929' to "n", '\u092A' to "p", '\u092B' to "ph", '\u092C' to "b",
        '\u092D' to "bh", '\u092E' to "m", '\u092F' to "y", '\u0930' to "r",
        '\u0931' to "r", '\u0932' to "l", '\u0933' to "l", '\u0934' to "l",
        '\u0935' to "v", '\u0936' to "sh", '\u0937' to "sh", '\u0938' to "s",
        '\u0939' to "h", '\u0958' to "q", '\u0959' to "kh", '\u095A' to "gh",
        '\u095B' to "z", '\u095C' to "r", '\u095D' to "rh", '\u095E' to "f",
        '\u095F' to "y",
    )

    private val nuktaOverrides = mapOf(
        '\u0915' to "q", '\u0916' to "kh", '\u0917' to "gh", '\u091C' to "z",
        '\u0921' to "r", '\u0922' to "rh", '\u092B' to "f", '\u092F' to "y",
    )

    private val vowels = mapOf(
        '\u0905' to "a", '\u0906' to "aa", '\u0907' to "i", '\u0908' to "ee",
        '\u0909' to "u", '\u090A' to "oo", '\u090B' to "ri", '\u090F' to "e",
        '\u0910' to "ai", '\u0913' to "o", '\u0914' to "au", '\u090D' to "e",
        '\u0911' to "o",
    )

    private val matras = mapOf(
        '\u093E' to "a", '\u093F' to "i", '\u0940' to "i", '\u0941' to "u",
        '\u0942' to "oo", '\u0943' to "ri", '\u0947' to "e", '\u0948' to "ai",
        '\u094B' to "o", '\u094C' to "au", '\u0945' to "e", '\u0949' to "o",
    )

    private val devanagariRegex = Regex("[\u0900-\u097F]+")

    fun toHinglish(input: String): String {
        if (!devanagariRegex.containsMatchIn(input)) return input
        return devanagariRegex.replace(input) { m ->
            val token = m.value
            if (token == "।" || token == "॥") "."
            else wordOverrides[token] ?: transliterateWord(token)
        }.replace("।", ".").replace("॥", ".")
    }

    private fun transliterateWord(word: String): String {
        val sb = StringBuilder()
        var i = 0
        val n = word.length
        while (i < n) {
            val ch = word[i]
            when {
                ch == '\u0964' || ch == '\u0965' -> sb.append('.')
                ch == '\u094D' || ch == '\u093C' -> {}
                ch == '\u0902' || ch == '\u0901' -> {
                    val next = if (i + 1 < n) word[i + 1] else '\u0000'
                    sb.append(if (next in "\u092A\u092B\u092C\u092D") 'm' else 'n')
                }
                ch == '\u0903' -> sb.append('h')
                vowels.containsKey(ch) -> sb.append(vowels[ch])
                consonants.containsKey(ch) -> {
                    var cons = consonants[ch]!!
                    var nextIdx = i + 1
                    if (nextIdx < n && word[nextIdx] == '\u093C') {
                        cons = nuktaOverrides[ch] ?: cons
                        i = nextIdx
                        nextIdx = i + 1
                    }
                    sb.append(cons)
                    if (nextIdx < n) {
                        val next = word[nextIdx]
                        when {
                            next == '\u094D' -> {
                                i = nextIdx
                            }
                            matras.containsKey(next) -> {
                                sb.append(matras[next])
                                i = nextIdx
                            }
                            next == '\u0902' || next == '\u0901' -> {
                                sb.append("an")
                                i = nextIdx
                            }
                            else -> {
                                val medialDrop = i > 0 &&
                                    nextIdx + 1 < n &&
                                    n > 2 &&
                                    consonants.containsKey(next) &&
                                    (matras.containsKey(word[nextIdx + 1]) ||
                                        word[nextIdx + 1] == '\u0902' ||
                                        word[nextIdx + 1] == '\u0901')
                                if (!medialDrop) sb.append('a')
                            }
                        }
                    }
                }
                ch in '\u0966'..'\u096F' -> sb.append((ch - '\u0966').toString())
                else -> sb.append(ch)
            }
            i++
        }
        return sb.toString()
    }
}
