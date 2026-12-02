# Verification scripts spec
Source: scripts/verify.ps1, scripts/analyze.ps1, scripts/check-architecture.ps1, scripts/context.ps1, scripts/e2e.ps1, scripts/coverage.ps1, scripts/flutter-environment.ps1, scripts/demo-video.ps1, scripts/demo-voiceover.ps1 (+ test/demo_video_test.dart, test/support/screenshot_support.dart, docs/media/demo-narration.txt) | Language: PowerShell | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
The automated gate for every change. Contract: verification.md (commands, coverage map, toolchain crash policy).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| verify.ps1 | scripts/verify.ps1:1 `param(FlutterSdk, Build, UseJitAnalyzer, Diagnostics, E2E)` | Full gate |
| e2e.ps1 | scripts/e2e.ps1:1 `param(FlutterSdk, Coverage, Diagnostics)` | Integration tests on the Windows embedder; -Coverage adds the unit coverage table |
| coverage.ps1 | scripts/coverage.ps1:1 `param(Lcov, Check)` | Per-file line coverage from lcov.info; -Check enforces 90% (domain/data/application) and 80% (presentation) |
| flutter-environment.ps1 | Resolve-FlutterSdk, Set-FlutterToolEnvironment, Invoke-CheckedTool | Shared SDK lookup, PUB_CACHE/TEMP, -1073741816 retry |
| analyze.ps1 | scripts/analyze.ps1:1 `param(FlutterSdk)` | Bounded JIT analysis-server fallback |
| check-architecture.ps1 | scripts/check-architecture.ps1:1-44 | Required harness files, layer boundaries, naming guards |
| context.ps1 | scripts/context.ps1:1-13 `param(Task)` | Print required contract specs for a feature |
| demo-video.ps1 | scripts/demo-video.ps1:6 `param(FlutterSdk, SkipRender, NoVoice, GifWidth, GifFps, GifLimitMB)` | README demo video: render frames from real widgets, encode docs/media/focustrack-demo.mp4 (+ voice-over unless -NoVoice) and .gif |
| demo-voiceover.ps1 | scripts/demo-voiceover.ps1:6 `param(Video, Narration, Voice, Rate, MaxRate)` | Offline voice-over: speak each docs/media/demo-narration.txt line with System.Speech (default Microsoft Zira Desktop) at its start time, mix (adelay, amix, loudnorm -16 LUFS, apad) and mux AAC into the MP4 with the video stream copied |
| demo_video_test.dart | test/demo_video_test.dart `_Demo.run` / `_Demo._scenes` | Frame renderer (skipped unless DEMO_FRAMES=1): DemoFrame (fake desktop, caption bar, pointer, end card) around the real FocusTrackApp |
| screenshot_support.dart | test/support/screenshot_support.dart `loadAppFonts`, `writeBoundaryPng`, `ScreenshotStore` | Shared real-font loading, RepaintBoundary PNG capture and neutral data path for layout_test renders and the demo |

## 3. Data Flows
- Gate: `verify.ps1 -> check-architecture.ps1 -> format check (lib, test, integration_test) -> analysis -> flutter test -> (-E2E) e2e.ps1 -> (-Build) release build`
- E2E: `e2e.ps1 -> mutex guard -> CMake install-prefix guard -> flutter test integration_test -d windows -> (-Coverage) flutter test --coverage -> coverage.ps1 -Check`
- Context: `context.ps1 -Task <feature> -> prints docs/specs/{README, index, product, architecture, edge-cases, verification, features} + feature contract`
- Demo video: `demo-video.ps1 -> DEMO_FRAMES=1 flutter test test/demo_video_test.dart (Invoke-CheckedTool, -1073741816 retry) -> work/demo/frames/NNNNN.png + frames.ffconcat (hold durations) + scenes.txt -> ffmpeg concat -> docs/media/focustrack-demo.mp4 (H.264, yuv420p, CRF 23, 30 fps, faststart, 1280x800) -> ffmpeg palettegen/paletteuse -> docs/media/focustrack-demo.gif (960 px, 12 fps; lower fps/width until <= 12 MB) -> print sizes -> (unless -NoVoice) demo-voiceover.ps1 -> SpeechSynthesizer per narration line (rate raised up to MaxRate until it fits its window) -> work/demo/voice/NN.wav -> ffmpeg adelay/amix/loudnorm/apad -> AAC 128k muxed into the MP4 (GIF stays silent)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| verify.ps1 | Fails closed; retries only exit -1073741816, max 3 | -FlutterSdk, -Build, -UseJitAnalyzer, -Diagnostics, -E2E |
| e2e.ps1 / coverage.ps1 | Integration journeys / coverage table; refuse while the app runs or the install prefix is pinned | -FlutterSdk, -Coverage, -Diagnostics / -Lcov, -Check |
| analyze.ps1 | Fails on errors/warnings or incomplete output | -FlutterSdk |
| check-architecture.ps1 | Throws on first violation | none |
| context.ps1 | Task ∈ prompts, settings, reports, storage, windows, ui, release, naming, architecture | -Task |
| demo-video.ps1 | Needs ffmpeg on PATH; fails closed; -SkipRender re-encodes existing frames; -NoVoice skips the voice-over | -FlutterSdk, -SkipRender, -NoVoice, -GifWidth (960), -GifFps (12), -GifLimitMB (12) |
| demo-voiceover.ps1 | Needs ffmpeg and an installed Windows voice; offline; replaces the MP4 in place; prints each line's start, length and rate | -Video, -Narration, -Voice, -Rate (0), -MaxRate (3) |

## 5. Edge Cases
- Host toolchain may exit -1073741816 (invalid handle) even after printing results; an empty or old log is not a pass.
- check-architecture rules: main.dart ≤30 lines and no class/Widget/Timer; domain imports no Flutter/dart:io/sibling layers; presentation has no MethodChannel/invokeMethod/store.change/data/todos/days; application has no BuildContext/data imports/store.change/data; package and identity names are FocusTrack (Daymark literals only in migration/compat files).
- Required harness files list (check-architecture.ps1:3) includes docs/specs/index.md; renaming or deleting specs breaks the gate.
- UI_SCREENSHOTS=1 writes widget renders to work/screenshots (not live Windows captures).
- Public renders never show the real data path: `ScreenshotStore.neutralPath` displays `C:\Users\you\AppData\Roaming\FocusTrack\focustrack.json` (the temp path contains the Windows user name). The store also uses `path` for its file I/O, so it is on only while frames render and off around every save.
- The demo test is skipped unless DEMO_FRAMES=1, so verify.ps1 never runs it; it uses fictional data, a temp store, the mocked channel, real fonts and `debugDefaultTargetPlatformOverride = windows`. Dates and clock times follow the day it is rendered; the check-in popup comes from the real 10 s timer after the test sets an in-memory overdue `nextPrompt`.
- e2e.ps1 refuses to run while FocusTrack/Daymark holds its mutex, and while build/windows/x64/CMakeCache.txt pins CMAKE_INSTALL_PREFIX: a pinned `runner/Release` prefix made the Debug test build install its exe, debug engine DLL and kernel_blob.bin over the Release folder (found 2026-12-02).
- The e2e Debug runner adds a tray icon and shows a window while it runs; the channel is mocked, so it never moves the window or writes the registry.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec; context.ps1 and check-architecture.ps1 now include docs/specs/index.md | context.ps1, check-architecture.ps1 |
| 2026-12-02 | uncommitted | Round 4 (E2E and coverage): e2e.ps1, coverage.ps1, verify.ps1 -E2E; shared helpers moved to flutter-environment.ps1; -Diagnostics now selects the expanded reporter; format check covers integration_test | verify.ps1, e2e.ps1, coverage.ps1, flutter-environment.ps1 |
| 2026-12-02 | uncommitted | Spec sync: Source line and Entry Points list e2e.ps1, coverage.ps1, flutter-environment.ps1 and -E2E; final evidence `verify.ps1 -E2E` exit 0 (64 tests, 12 E2E) | verify.ps1, e2e.ps1, coverage.ps1 |
| 2026-12-02 | uncommitted | Demo video: scripts/demo-video.ps1 + test/demo_video_test.dart (DEMO_FRAMES=1); shared test/support/screenshot_support.dart (fonts, PNG capture, ScreenshotStore neutral data path) now used by layout_test | demo-video.ps1, demo_video_test.dart, screenshot_support.dart, layout_test.dart |
| 2026-12-02 | uncommitted | Voice-over: scripts/demo-voiceover.ps1 + docs/media/demo-narration.txt (offline System.Speech, timed to scenes, loudness-normalised); demo-video.ps1 calls it unless -NoVoice | demo-voiceover.ps1, demo-video.ps1 |
