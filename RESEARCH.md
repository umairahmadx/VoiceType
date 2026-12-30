# TinyASR Research Notes (December 2026)

This document summarizes our technical research on **Telegram's ~34 MB offline speech-to-text model (TinyASR)** and how **VoiceType** integrates it into an open-source Flutter app with a system-wide floating Extension Flow Button.

## 1. What Is Telegram's ~34 MB Voice-to-Text Model?

- **Name:** **TinyASR** (built by Dmytro Karaush / Telegram Messenger)
- **GitHub:** <https://github.com/dkaraush/tinyasr>
- **Hugging Face:** <https://huggingface.co/TelegramMessenger/TinyASR>
- **Web Demo:** <https://dkaraush.github.io/tinyasr/web/>
- **Benchmarks:** <https://dkaraush.github.io/tinyasr/benchmark.html>
- **License:** **Apache-2.0** (both the GitHub library and the quantized/float32 model packs).
  - Note: Early launch articles and the initial `crates.io` release carried GPL-3.0, before Telegram relicensed GitHub + Hugging Face to Apache-2.0 with an app-store exception. **Build from GitHub** to ensure Apache-2.0 compliance.

## 2. Key Technical Specs

| Property | Specification |
| --- | --- |
| Architecture | Quantized INT4 **Zipformer / Zapformer** encoder + transducer (~60M params) |
| Pack size | **28.7 – 37.9 MiB** gzipped per pack (~34 MiB typical), **38 modular packs** |
| Coverage | **75 languages & script variants** |
| Runtime RAM | ~100–120 MiB active (independent Linux tests peaked ~166 MiB; audio buffer stays ~2–3 MiB via sliding window) |
| Inference hardware | **CPU-only**, zero runtime dependencies; hand-tuned SIMD for ARM (`i8mm`, `dotprod`, `NEON`), x86-64 (`AVX-512 VNNI`, `AVX-VNNI`, `AVX2`, `AVX`), WASM (`SIMD128`, `Relaxed SIMD`) |
| Reported speed | ~48× realtime (Galaxy Z Fold7), ~155× realtime (Apple M5 Pro, 4 threads), ~65×–90×+ realtime (WASM) |
| Audio format | **Mono float32 PCM, 16 kHz, `[-1.0, 1.0]`** |
| Bundled micro-models | **Silero VAD** v5/v6 (speech gating + end-of-turn), **`tinypar`** (~700 KB paragraph/line-break splitter), **`tinylid`** (~4 MiB, 4-bit Whisper-tiny encoder, 78-language spoken LID) |
| Output features | Punctuation, capitalization, word-level timestamps, automatic paragraph breaks (`\n` / `\n\n`), end-of-turn (`eou`) probability |
| Training data | Primarily **YODAS v3** (ESPnet, CC BY 3.0). Uzbek pack collaborated with `kotib.ai`. |

## 3. Critical Integration Rule (C API v10)

Per `include/tinyasr.h` (API version `10`):

1. **One language per recognition session.** `tinyasr_session_new` and `tinyasr_file_new` require **exactly one** language code (e.g. `"en"`, `"hi"`, `"uz-Cyrl"`, `"ku-Sorani"`). Passing `NULL`, `""`, or a comma-separated list (`"en,ru"`) returns an error.
2. **Automatic language detection is a separate pre-step.** Use **`tinylid`** (`include/tinylid.h`, ~4 MiB) paired with Silero VAD (`tinylid_set_vad`) so music/noise/silence are ignored, then pass the detected code into `tinyasr_session_new`.
3. **Two-pass decoding:**
   - **Pass 1 (streaming greedy):** fast live `partial` JSON events (`open` + `tail`).
   - **Pass 2 (full-context beam search, default `beam=4`):** accurate `commit` events, plus optional `replace` event at finish when `tinypar` is loaded.
4. **JSON Event Contract (`tinyasr_session_push` / `tinyasr_session_finish`):**
   - `{"type":"commit","words":[{"text":"Hello,","start":0.52,"end":0.9}]}`
   - `{"type":"replace","words":[...]}` (at finish when `tinypar` is set)
   - `{"type":"partial","open":[...],"tail":[...]}`
   - `{"type":"eou","at":3.1,"p":0.93}` (`p > 0.5` sentence ended)
5. **Context biasing:** `tinyasr_session_set_context(s, title, description, caption, score)` boosts rare/proper nouns (default `score = 1.5`).
6. **Android threading & performance:** Pin the worker thread to the phone's big cores (via `cpu_capacity` >= 90% of max and `sched_setaffinity`) and pass that big-core count to `tinyasr_set_threads(m, big)`. Mixing big & little cores is often slower because steps wait for the slowest thread.
7. **Memory safety:** Prefer `tinyasr_load_file(asr_path, vad_path, err, err_len)` over `tinyasr_load(...)` so the `.tzf` file streams one tensor at a time without duplicating the raw file buffer in RAM.

## 4. Benchmark Highlights (Self-Reported FLEURS WER %)

Lower is better:

| Language | Pack Size | TinyASR | Google ML Kit | Apple Speech | Whisper Small |
| --- | ---: | ---: | ---: | ---: | ---: |
| English | 31.9 MiB | 7.8 | 11.6 | 7.4 | 6.7 |
| Russian | 31.9 MiB | 5.1 | 11.6 | — | 10.0 |
| Hindi | 30.4 MiB | **10.4** | 26.5 | 26.1 | 67.6 |
| Urdu | 30.4 MiB | **13.1** | — | 92.1 | — |
| Arabic | 29.8 MiB | **5.0** | — | — | 28.0 |
| German | 30.8 MiB | 7.7 | 13.6 | 6.8 | 10.1 |
| Spanish | 30.7 MiB | 5.7 | 7.4 | 4.9 | — |
| Japanese | 37.0 MiB | 7.7 | 11.9 | 6.2 | — |
| Bengali | 34.2 MiB | **14.4** | — | 71.4 | — |
| Telugu | 37.0 MiB | **21.2** | — | 61.1 | — |
| Tamil | 37.0 MiB | **25.0** | — | 85.9 | — |
| Khmer | 28.7 MiB | 8.6 | — | — | — |
| Kurdish (Kurmanji) | 35.1 MiB | 34.8 | — | — | — |

Across 209 published test sets (73 languages), TinyASR beats Whisper Small on **193/197** shared tests, Google ML Kit on **74/80**, and splits **35/70** with Apple Speech.

### Known Limitations
- Multi-speaker overlapping/meeting audio (e.g., English AMI WER ~27.7% vs Apple Speech 20.6%) and no built-in speaker diarization.
- Weakest on low-resource dialects like Kurmanji Kurdish (34.8% WER) and Tamil (25.0% WER).
- Heavy English jargon / Whisper Large v3 (3.1 GB) still wins on clean/noisy English accuracy.
- 10 of 40 published float32 checkpoints are dequantized from INT4 rather than original training weights.

## 5. Extension Flow Button Platform Strategy

| Platform | System-Wide Floating Button | Direct Typing Mechanism |
| --- | --- | --- |
| **Android** | ✅ `WindowManager` overlay (`SYSTEM_ALERT_WINDOW`) inside a `foregroundServiceType="microphone"` service | **`AccessibilityService`** (`ACTION_SET_TEXT` / `ACTION_PASTE` fallback into the currently focused `AccessibilityNodeInfo` editable field) |
| **iOS** | ❌ Not permitted by iOS sandbox over other apps | Custom **iOS Keyboard Extension** (`UIInputViewController.textDocumentProxy.insertText`) + Action Button / Share Extension |
| **Web / Demo** | In-app floating simulator bubble | TinyASR WebAssembly (`SIMD128` / `Relaxed SIMD`) — future adapter |
