# VoiceType Architecture & Elephant-Goldfish Audit (v2)

This document records the **Elephant-Goldfish Model (EGM)** cold audit of VoiceType v1 and specifies the **MVVM + Riverpod v3 + Dio** architecture replacing it.

## 1. Clarification: Why `dio` + `flutter_riverpod`?

- **`dio`** is Dart/Flutter's HTTP networking client (not a UI state management library). VoiceType uses **`dio`** in the **Data layer** (`PackDownloadService`) for real Hugging Face `.tzf.gz` downloads with `CancelToken`, real `onReceiveProgress`, timeouts, bounded retry, status validation, and mockable `HttpClientAdapter` for unit tests.
- **`flutter_riverpod` v3** (`Notifier` / `NotifierProvider` / `Provider`) is used for compile-time safe **MVVM state management** and dependency injection, matching Flutter's official app architecture guide (`docs.flutter.dev/app-architecture/guide`).

## 2. Target MVVM Layer Boundaries (Enforced by Automated Tests)

```
┌──────────────────────────────────────────────────────────┐
│ UI Layer: lib/ui/views/ & lib/ui/widgets/                │
│   - Thin ConsumerWidget / ConsumerStatefulWidget         │
│   - Reads ViewModel state; triggers ViewModel intents    │
│   - Never imports lib/data/, dio, dart:ffi, or           │
│     MethodChannel directly                               │
└───────────────────────────┬──────────────────────────────┘
                            │ watches / calls
┌───────────────────────────▼──────────────────────────────┐
│ ViewModel Layer: lib/ui/view_models/                     │
│   - Riverpod v3 Notifier classes                         │
│   - Focused single-responsibility ViewModels:            │
│     NavigationVm, PermissionsVm, PacksVm, SettingsVm,    │
│     OverlayVm, DictationVm                               │
│   - Never imports material_ui widgets or dio directly    │
│   - Guards async continuations with ref.mounted          │
└───────────────────────────┬──────────────────────────────┘
                            │ calls
┌───────────────────────────▼──────────────────────────────┐
│ Data Layer: lib/data/repositories/ & lib/data/services/  │
│   - Repositories: single source of truth + state rules   │
│   - Services: Dio downloader, TinyASR FFI/runtime,       │
│     OverlayPlatformService (MethodChannel/EventChannel)  │
└───────────────────────────┬──────────────────────────────┘
                            │ uses
┌───────────────────────────▼──────────────────────────────┐
│ Domain Layer: lib/domain/                                │
│   - Pure immutable models, value objects, TextDelta      │
│   - Zero Flutter / Dio / FFI / Platform imports          │
└──────────────────────────────────────────────────────────┘
```

These boundaries are enforced deterministically by `test/architecture_guardrails_test.dart` on every test run and CI push.

## 3. Audit Issues & Root Fixes

### Block 1 — State Management & Flutter UI
| Severity | Issue (v1) | Root Fix (v2) |
| --- | --- | --- |
| CRITICAL | Full `committedText` sent every tick while Android *inserts* at cursor (quadratic duplication) | `TextDeltaTracker` computes exact incremental deltas (`delta` string only) with CJK/no-space script awareness |
| HIGH | Un-guarded `notifyListeners()` after `await` | Riverpod v3 `Notifier` + `ref.mounted` guard after every `await` |
| HIGH | Duplicate `floatingButtonEnabled` / `showInAppBubbleSimulator` flags + ignored `startOverlay` failure | Single `OverlayMode` enum (`off`, `systemOverlay`, `simulator`) in `OverlayVm` with serialized generation counter |
| HIGH | `TextEditingController` mutated inside `build()` | Synced exclusively via `ref.listen` side effect in `TestLabView` |
| HIGH | God-object `AppController` rebuilding entire `MaterialApp` every tick | 6 focused ViewModels; `VoiceTypeApp` watches only `themeMode` & `stage` |
| HIGH | Permissions never refreshed on app resume | `WidgetsBindingObserver` in `VoiceTypeApp` triggers `permissionsVm.refresh()` on `resumed` |
| MEDIUM | Rapid overlay toggle race | Serialized async transition token (`_transitionSeq`) in `OverlayVm` |
| MEDIUM | Missing `onError`, missing manual `stopDictation` duration, empty `injectText`, dictating uninstalled pack | Explicit error state, duration computed on both stop & EOU, empty deltas skipped, `isPackInstalled` checked before dictation |
| MEDIUM | `FloatingBubbleSimulator` off-screen / expanded pill clipping | Re-clamps stored offset on viewport resize using actual width (`pillWidth` vs `bubbleSize`) |
| LOW | `_contextController` reset when leaving Studio | Initialized from `settingsVm.contextBiasing` in `initState` |

### Block 2 — Android Overlay & AccessibilityService
| Severity | Issue (v1) | Root Fix (v2) |
| --- | --- | --- |
| CRITICAL | Dead `overlayEvents()`, static `EventSink` leak, missing main-thread `Handler`, `START_STICKY` detached bubble, one-way recording state | `OverlayVm` subscribes to `overlayEvents()`; `MainActivity` posts on `Looper.getMainLooper()`, clears sink on detach/destroy; `syncRecordingState` keeps bubble color in sync |
| CRITICAL | Android 14+ `microphone` FGS `SecurityException` crashes & `START_STICKY` background restart | Service runs as `FOREGROUND_SERVICE_TYPE_SPECIAL_USE` when idle, promotes to `FOREGROUND_SERVICE_TYPE_MICROPHONE` only while actively recording with `RECORD_AUDIO` granted; `START_NOT_STICKY`; catches `SecurityException` & `ForegroundServiceStartNotAllowedException` |
| CRITICAL | `AccessibilityService.typeText`: ignores `textSelectionStart` / `-1`, no `isPassword`/`isEditable`/`isShowingHintText` guards, node binder leak, clipboard clobber, unconditional leading space, stale `isEnabled()` | Full guards, `try/finally` node cleanup (`recycle()` on `< API 33`), proper selection replacement & append-at-end on `-1`, cursor restoration via `ACTION_SET_SELECTION`, multi-window fallback, script-aware spacing, clipboard save/restore on `ACTION_PASTE`, `AccessibilityManager` check |
| HIGH | `MainActivity` returns permission result before user answers dialog | Tracks pending `MethodChannel.Result` for `microphone`/`notifications` in `onRequestPermissionsResult`; returns honest state for Settings-launched permissions |
| HIGH | `FloatingMicService`: unguarded `addView`/`updateViewLayout`/`removeView`, no `onConfigurationChanged`, hardcoded drag threshold/offsets, missing `ACTION_CANCEL` & `performClick()` | Guarded `WindowManager` calls, `onConfigurationChanged` re-clamp, `ViewConfiguration.scaledTouchSlop`, dp-scaled padding/margins, `ACTION_CANCEL`, `performClick()`, updated `contentDescription` |
| MEDIUM | Notification has no tap intent, no stop action, static text | `PendingIntent` to reopen app + Stop action + live recording/idle notification update |

### Block 3 — TinyASR Engine & FFI
| Severity | Issue (v1) | Root Fix (v2) |
| --- | --- | --- |
| CRITICAL | Native library not wired into streaming; misleading `runtimeLabel` | Honest `runtimeLabel` distinguishing `Preview Engine` vs `Native FFI (linked, PCM capture pending)` |
| HIGH | `StreamController` leak & cross-session cancel race | Each session owns a unique `_sessionId` token; `stop()` closes the active controller before nulling; cancelled old session cannot stop a newer session |
| MEDIUM | `tryLoad()` masks errors, unchecked `tinyasrSetParaFile`, missing NUL terminator bound, `jsonDecode` unguarded | Strict version check (`tinyasrVersion() == 10`), NUL-terminated error buffer, checked return codes, `try/catch` in `TinyAsrEventParser`, safe `WordTimestamp.fromJson` type checks |

### Block 4 — Pack Downloads & Catalog
| Severity | Issue (v1) | Root Fix (v2) |
| --- | --- | --- |
| CRITICAL | Fake `Timer.periodic` downloads | Real **Dio** `PackDownloadService` with `CancelToken`, real `onReceiveProgress`, timeouts, bounded retries, status checks, and mockable `HttpClientAdapter` (with offline preview fallback toggle when no real filesystem exists on Web) |
| HIGH | `removePack` vs download race & `packById` throwing `StateError` | `removePack` cancels active `CancelToken` before removing; `packByIdOrNull` validates IDs safely |
| MEDIUM | Hardcoded `'en-ru-uk'` in 3 files | Derived strictly from `LanguagePack.isPreloaded` across the entire app |
| MEDIUM | Removing active pack leaves dictation running | `PacksVm`/`DictationVm` stops active dictation and switches language safely |

### Block 5 — Deterministic Guardrails
1. Strict `analysis_options.yaml` (`strict-casts`, `strict-inference`, `strict-raw-types`, `unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `avoid_print`, `prefer_final_locals`).
2. `test/architecture_guardrails_test.dart` checking import graph boundaries across `lib/domain/`, `lib/data/`, `lib/ui/view_models/`, `lib/ui/views/`, and `lib/ui/widgets/`, plus forbidding legacy `AppController`, `print(`, and unguarded `TextEditingController.text =` mutations inside `build()`.
3. Step-by-step unit & widget tests verified by independent Goldfish subagents.
