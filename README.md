# VoiceType

Open-source **Flutter** offline voice-to-text app with a floating **Extension Flow Button**, powered by **Telegram's TinyASR** (~34 MiB INT4 quantized models covering 75 languages & script variants).

> **Apache-2.0 Licensed** · Zero cloud · Zero API keys · Audio never leaves your device.

## Highlights

- **Floating Extension Flow Button (Android)** — Tap a draggable screen-edge bubble over any app, speak naturally, and VoiceType types directly into the focused input field via Android's `AccessibilityService` (with clipboard/paste fallback).
- **Powered by Telegram TinyASR (`dkaraush/tinyasr`)** — Clean `dart:ffi` C API v10 bindings (`tinyasr_load_file`, `tinyasr_session_*`, `tinyasr_set_threads`, `tinyasr_set_para_file`, `tinyasr_file_*`) plus a built-in interactive demo engine so the entire UI runs and tests cleanly even before compiling the Rust native library.
- **75 Languages & Script Variants** — Searchable catalog grouped into TinyASR's real modular packs (28.7–37.9 MiB each), complete with FLEURS & Common Voice 17 WER/CER benchmarks vs. Google ML Kit & Apple Speech, RTL support, and sample test phrases.
- **Onboarding & Permission Wizard** — Guided setup for Microphone, Display Over Other Apps (`SYSTEM_ALERT_WINDOW`), Accessibility Service (direct typing), and Foreground Notifications.
- **Multilingual Test Lab** — Pulsing mic studio with live waveform, two-pass streaming output (`partial` vs `commit` / `replace`), word-level timestamps, end-of-turn (`eou`) confidence indicator, context biasing, auto-detect language (`tinylid`) mode, and an in-app floating bubble simulator.

## Platform Support

| Platform | Status | Floating Button |
| --- | --- | --- |
| **Android** | Full native service architecture | `SYSTEM_ALERT_WINDOW` + `AccessibilityService` + Foreground Service (`microphone`) |
| **iOS** | App UI & FFI ready | iOS sandbox forbids overlays over other apps; planned Custom Keyboard Extension |
| **Web** | Builds & runs interactively | In-app floating bubble simulator (TinyASR WASM adapter planned) |

## Quick Start

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Building Native TinyASR Library (Android)

See [RESEARCH.md](RESEARCH.md) for deep technical details on TinyASR, then run:

```bash
# Requires Rust, cargo-ndk, and Android NDK
./scripts/build_tinyasr_android.sh
```

This clones `https://github.com/dkaraush/tinyasr.git` (Apache-2.0 — not the older GPL-3.0 crates.io release), compiles `libtinyasr.so` for `arm64-v8a` and `armeabi-v7a`, and copies headers/libraries into `android/app/src/main/jniLibs/`.

## License

VoiceType is released under the [Apache License 2.0](LICENSE).

- Speech engine & models: [Telegram TinyASR](https://github.com/dkaraush/tinyasr) / [Hugging Face](https://huggingface.co/TelegramMessenger/TinyASR) (Apache-2.0)
- Voice activity detection: Silero VAD (MIT)
- Uzbek model collaboration: `kotib.ai`
