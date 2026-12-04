# Validation record — architecture/harness refactor, 2026-11-02

Changes:
- main.dart reduced from approximately 1,600 lines to a 7-line bootstrap/compatibility entrypoint.
- Separate app composition/theme, feature views, ChangeNotifier workflow controller, typed repository contract/entities, pure report formatter, JSON adapter/migration and Windows adapter.
- Added specs-first AGENTS.md, task context loader, source/spec/test maps, edge-case contracts, architecture guards and verification scripts.
- Preserved version 1.2.1+4, JSON v1, legacy identifiers and existing app behavior.

Evidence:
- Architecture boundary script passed.
- JIT static analyzer completed without errors/warnings.
- Formatter reports 27 Dart files already formatted.
- 15 tests passed, including new report format and failed-save rollback/retry coverage. Successful verbose Flutter test run exited 0 (work/architecture-test-verbose.log).
- Refreshed widget renders reviewed: Preferences and activity popup. Responsive layout test passed.
- Normal Flutter Windows Release build succeeded, exit 0, zero native warnings/errors (work/architecture-build-verbose.log). Launcher target rebuilt.

Environment limitation:
Some host Dart/Flutter invocations intermittently exit -1073741816 (invalid handle), even after printing results. The combined verify command was exercised but stopped at this host failure during formatting; individual analysis, test and build commands were validated separately. The harness fails closed and retries that code at most three times; diagnostics and JIT analysis are available. A printed pass from a crashed process alone was not accepted as complete evidence.

Not performed:
Live Windows tray/sign-in/clipboard/monitor matrix, reboot or clean-PC testing. No new distribution ZIP is published by this structural refactor; existing dist packages remain earlier artifacts. The project-local Release executable is rebuilt.

## Latest rebuild and launcher cleanup — 2026-11-02
Removed obsolete Launch Daymark.cmd and build/windows/x64/runner/Release/daymark.exe. Launch FocusTrack.cmd remains the project launcher.
Rebuilt latest source using normal Flutter Release build: exit 0, zero warnings/errors (work/latest-build-out.log).
Refreshed dist/FocusTrack-1.2.1-Windows-x64 and its ZIP. Extracted archive and verified all 25 manifest files.
Earlier distribution versions remain historical artifacts; the previous 1.2.1 folder was moved under ignored work/release-* for recovery.
Application source was unchanged during this cleanup; the preceding 15-test and clean-analysis evidence still applies. No live app launch or clean-PC test was performed in this rebuild.

## Complete current-identity rename — 2026-11-02
Version 1.2.2+5: package focustrack; FocusTrackApp/FocusTrackStore; focustrack/windows channel on both sides; CMake/IDE names updated. Current mutex uses FocusTrack and retains an isolated legacy gate to prevent concurrent older versions.
Remaining former-name literals are confined to migration inputs, legacy registry/mutex compatibility, migration tests and historical/upgrade documentation.
Offline pub get exited 0; package configuration confirms focustrack. Architecture/naming checks and static analysis passed. All 15 tests passed with exit 0 (work/rename-test.log).
Initial Flutter build hit the host invalid-handle failure. Generated Windows INSTALL project then built successfully through MSBuild with exit 0 (work/rename-native-build.log).
Packaged 1.2.2 and verified all 25 extracted manifest files. Live mixed-version launching/startup registration and clean-PC behavior remain manual checks.

## Public repository preparation — 2026-11-02
MIT selected by the owner. Added README with fictional-data screenshots, build/use/privacy instructions and CONTRIBUTING.md. Expanded ignores for personal data, credentials and generated binaries. Development scripts now discover Flutter from PATH/FLUTTER_ROOT or an explicit parameter; screenshot font discovery uses package configuration.
15 tests passed after the documentation/screenshot-fixture update; static analysis clean. Screenshot-specific icon path issue found during visual review and corrected before publication.
No application runtime changes in this preparation. The existing 1.2.2 Release binary is reused with updated license/notices packaging.

## Module specs and Claude Code harness — 2026-12-01
Added project-spec-builder module specs under docs/specs/<module>/ (7 modules: 7 spines + 18 submodule specs, plus index.md), traced from entry points by line range at commit 2cc34a8. Added .claude/agents (4) and .claude/skills (3), CLAUDE.md with harness change history, spec-builder blocks in AGENTS.md/CLAUDE.md, `_workspace/` ignore. context.ps1 now also prints index.md and module spec paths; check-architecture.ps1 requires index.md.
No application source changed. Evidence: check-architecture.ps1 exit 0 (boundaries + naming passed); context.ps1 -Task reports and -Task architecture print index.md and module spec paths; all 18 submodule specs contain the six required sections; largest spec 58 lines; Flutter analysis/tests were not rerun because lib/ and test/ are unchanged.

## Day-wise to-dos, start of day, Day planner redesign, rich widgets, E2E — 2026-12-02
Changes: tasks stored per day (`taskDays`) with silent carry-over of unfinished tasks (`carriedFrom`); once-per-day start-of-day dashboard (`dayStartedOn`); "Day planner" redesign (Today / Days / Preferences) and rich widgets (glance rings, week strip, month heatmap, day summary, preset cards, popup preview, motion); review fixes (TaskListChanged refusal, tick/open order, focus ring); `loadApp`; best-effort `.bak` rewrite; E2E and coverage tooling; snackbar placement fix. JSON schema v1, channel method names and mutex names unchanged; no native code change except a comment in flutter_window.cpp. Specs synced this round (line refs rechecked, index, architecture map, verification coverage map).

Evidence (fresh runs reported by the implementer and verifier; not re-run by the spec keeper):
- `scripts/verify.ps1 -E2E` exit 0: architecture boundaries and naming passed, analyzer "No issues found!", 64 unit/widget tests passed, 12 end-to-end tests passed on the Windows embedder, "Verification passed." No -1073741816 retries were reported for these runs.
- `scripts/e2e.ps1 -Coverage` (Round 4, 62 unit tests): line coverage 99.0% (1821/1840); every lib/ file above the 90% (domain/data/application) and 80% (presentation) targets; integration tests are not part of the coverage numbers. Not repeated after the later snackbar test and the 64-test count.
- Release build rebuilt from the current tree (orchestrator).
- Live test of the Release build on Windows with a temporary APPDATA (seeded: yesterday's tasks, `dayStartedOn` yesterday, `startupInitialized` true so no registry write). Observed: start of day opened the dashboard by itself with 2 carried tasks and the next check-in reset to now+10; add task (Enter), check task, dashboard log; the check-in ring opened the popup at the bottom right above the taskbar without a taskbar button; task chip prefill; Log -> checklist "Note saved", complete, Done hid to the tray; tray left-click reopened the dashboard with state kept; Days and Preferences rendered in Bahnschrift; the close button hid the window and the process kept running. JSON on disk matched exactly (yesterday kept only the finished task, `carriedFrom` set, `nextPrompt` moved by the popup log, `dayStartedOn` today).
- Bug found live and fixed: the full-width floating snackbar covered the rail "Log now" button for about 4 s. Fix in lib/presentation/workspace_shell.dart (`onMessage` margin left = rail width + 24). Regression test interaction_test.dart "Confirmation snackbar never covers Log now at <size>" (1280x900, 760x600), verified failing without the fix and passing with it.

Not verified / manual checks remaining:
- Tray right-click menu (Log now / Quit).
- Sign-in startup and foreground lock (dashboard foreground, no popup).
- Wake from sleep on a new day.
- Multi-monitor placement of dashboard and popup.
- Clipboard paste into another app (E2E reads the clipboard back inside the test only).
- Keyboard focus outline (2px) and 44/48px targets at real DPI.
- Upgrade of a real pre-change user file and downgrade safety (synthetic fixtures only).
- Clean-PC run; package-windows.ps1 and SHA256SUMS were not re-run for this change (no new distribution ZIP).

## New app icon, 1.3.0 package, minimized-window fix — 2026-12-02
Changes: new app icon (windows/runner/resources/app_icon.ico, 16–256 px drawn natively by scripts/make-icon.ps1: ink squircle, paper check-in ring, marigold "now" dot, check mark above 24 px); the tray loads the small-icon frame (LoadImage SM_CXSMICON) instead of scaling the 32 px one; version 1.3.0+6 (pubspec, Preferences label, package name, START-HERE updated together); START-HERE describes the new icon, day-wise tasks, start of day and Days.

Bug found live and fixed: a dashboard minimized without the minimize command (Win+M, or a tool that minimizes windows) never reopened from the tray, and a due check-in would never show (prompt stuck, later reminders blocked), because Flutter pauses frames while the window is minimized and the controller waited for the next frame before every native window call. Fix: `_nextFrame` bounds that wait to 300 ms (workspace_controller.dart); the native `prompt` handler restores a minimized window straight into the popup rect without activation; `MainWindow` keeps a minimized-from-maximized dashboard maximized. Regression test workspace_controller_test.dart "popup and tray open still reach Windows when frames pause", verified failing without the fix (Expected: contains 'prompt', Actual: []) and passing with it.

Evidence (run by the orchestrator):
- `scripts/verify.ps1 -Build -E2E` exit 0: analyzer clean, 65 unit/widget tests, 12 end-to-end tests, Release build.
- `scripts/package-windows.ps1` built dist/FocusTrack-1.3.0-Windows-x64 and its ZIP (SHA256 4E94A210D48875488A8A7326CF39CB28E0031AE2B0291CAAF1753EFE001BCB67, VC145 CRT); the ZIP was extracted and all 26 manifest hashes matched; no personal JSON inside; exe FileVersion 1.3.0+6.
- Live, deployed package against the owner's real data (backed up first to %APPDATA%\FocusTrack-backup-before-1.3.0): first launch of the day opened the dashboard and wrote `dayStartedOn`; existing notes kept; the new icon shows in the title bar, taskbar and tray. Minimize button -> hidden to tray -> tray click reopened. Win+M -> tray click reopened (failed before the fix). Interval set to 1 minute, Win+M, the check-in popup appeared bottom right above the taskbar without a taskbar button; Skip logged nothing; tray reopened the full-size dashboard; interval restored to 60 minutes.
- Note: under Windows PowerShell 5.1 the package script's `$PSScriptRoot` defaults resolved empty in this environment; passing -ReleaseDirectory and -OutputDirectory explicitly works.

Still manual: tray right-click menu, sign-in startup/foreground, wake from sleep, multi-monitor, keyboard focus outline, clean PC.

## Wide Preferences and Light / Dark / System theme — 2026-12-02
Changes: Preferences shows two top-aligned columns when the page is at least 960px wide (the brief said 1000; 960 was accepted because a 1280px window has a page column of about 996px) and one column below. New Appearance card with Light, Dark and System default; `themeMode` optional JSON key (version stays 1; absent or invalid reads as system); outbound native method `theme` ("light" | "dark" | "system") for the title bar; FocusPalette replaces the fixed colour tokens; option and preset cards have visible keyboard focus and hover; Preferences save errors (theme, startup, interval) show once as the shell snackbar. Review round 2 fixed focus/hover, error placement, light-mode text colours, a missing registry value (System = light title bar), the disabled state while busy and live System following.

Evidence:
- Round 1 (verifier): `scripts/verify.ps1 -Build -E2E` exit 0: 72 unit/widget tests, 13 end-to-end tests, Release build OK. (The `_workspace/03_verifier_evidence.md` file was not present when this was written; the figures come from the orchestrator's hand-off.)
- Round 2 (implementer): `scripts/verify.ps1` without E2E or Build: 76 tests passed (4 new).
- Round 2 full verification (orchestrator): `scripts/verify.ps1 -Build -E2E` exit 0 — format 40 files unchanged, analyzer "No issues found!", 76 unit/widget tests, 13 end-to-end tests (incl. "Appearance: Dark is saved, applied and kept after a restart"), Release build OK.
- Reviewer re-check: all six findings resolved. Remaining nits: keyboard focus drops after activating an option card while busy (same as disabled FilledButtons); the press ripple is hidden under the opaque card.

Not verified / manual checks remaining (native runner changes in win32_window.cpp and flutter_window.cpp are only covered by the Release build compiling, not by behaviour tests):
- Title-bar colour per mode (Light, Dark, System default).
- Live Windows light/dark switch with System default (dashboard visible, hidden in the tray, popup open). If the title bar does not update, move the `WM_SETTINGCHANGE` check into `FlutterWindow::MessageHandler` before `HandleTopLevelWindowProc`.
- An explicit Light or Dark choice is kept when the Windows colour changes.
- The popup in dark.
- Windows 10 title-bar repaint after a theme change.
- Keyboard focus visibility of the option cards by hand at real DPI.

## README demo video, screenshots, Days search fix, 1.3.0 release — 2026-12-02
- New: scripts/demo-video.ps1 + test/demo_video_test.dart (skipped unless DEMO_FRAMES=1) render a 73.9 s tour from the real widgets with fictional data: docs/media/focustrack-demo.mp4 (2.7 MB, 1280x800, H.264) and focustrack-demo.gif (6.5 MB, 960x600, 12 fps) for inline README playback. test/support/screenshot_support.dart shares font loading/capture and `ScreenshotStore`, which shows the neutral path `C:\Users\you\AppData\Roaming\FocusTrack\focustrack.json` only while frames render (screenshots previously exposed the local Windows user folder; none of those were published).
- README screenshots refreshed from work/screenshots (light and dark), app icon added, download links point at the v1.3.0 release assets.
- Bug found while rendering the demo and fixed: the Days search filter outlived the search box (returning to Days showed a filtered timeline under an empty field). The field is now bound to `WorkspaceController.search`. Test interaction_test.dart "Days search keeps its text and filter after leaving the page", verified failing without the fix and passing with it.
- Evidence: `scripts/verify.ps1 -Build -E2E` exit 0 — format clean, analyzer "No issues found!", 77 unit/widget tests passed (1 skipped: the demo renderer), 13 end-to-end tests, Release build.

## Demo video voice-over — 2026-12-02
- New scripts/demo-voiceover.ps1 and docs/media/demo-narration.txt: seven narration lines spoken offline by the Windows voice "Microsoft Zira Desktop" (System.Speech; nothing leaves the PC), each placed at its scene start; lines too long for their window are spoken faster (final rates 0–2), never cut. demo-video.ps1 runs it unless -NoVoice. The GIF stays silent.
- Evidence: `demo-video.ps1 -SkipRender` exit 0; MP4 3.6 MB with H.264 video 73.93 s and AAC 48 kHz stereo audio 73.92 s; integrated loudness -15.9 LUFS, peak -1.4 dBFS (no clipping); speech onsets measured at 9.5, 21.7, 31.2, 44.3, 56.1 and 70.0 s against cues 9.4, 21.6, 31.1, 44.2, 56.0 and 69.9 s; no line overlaps the next.
- Not verified: listening quality by a person (pronunciation, pacing).

## Scenario coverage pass — 2026-12-04
- Goal: raise line coverage through user scenarios (tap, type, Enter, Tab, window sizes, read-only file, launch), not by calling helpers. New file test/scenarios_test.dart.
- Result: baseline 98.0% (2111/2153 lines, 77 tests passed, 1 skipped) -> 99.9% (2102/2105 lines), 94 tests passed, 1 skipped (demo renderer). Every lib/ file is at 100% except the three lines below.
- Scenarios added: Enter in the task field adds and saves a task; Days recent-days tile shows that day; checklist shows "Could not save" on a read-only data file and saves after the file is writable again; Tab shows a visible focus outline on buttons and task checkboxes; Days and Preferences fit at 744/760/959/960/1184/1244 x 600 at text scale 1.0 and 1.25 (12 tests); bootstrap launched over a temporary APPDATA.
- Dead code removed (no behavior or visual change): `segmentedButtonTheme` (no SegmentedButton in lib/), `FocusPalette.copyWith` parameters (now `copyWith() => this`), the `select` wrapper in reports_view.dart, the narrow `< 480` column in day_summary.dart and the narrow `< 400` column in preferences_view.dart (unreachable: at least 484 / 418 px wide at every width the window allows; math in `_workspace/02_implementer_changes.md`).
- Product bugs found: none. Read-only save shows the error and rolls back; retry saves.
- Test seam: `bootstrap([Map<String, String>? environment])`; main.dart still calls `bootstrap()`.
- Remaining uncovered lines, with reasons:
  - lib/app/app_theme.dart (`FocusPalette copyWith() => this;`, :116 per the implementer, :115 per lcov): required ThemeExtension override; the app never derives a palette. No fake caller added.
  - lib/app/bootstrap.dart:13 (`environment ?? Platform.environment`): the default only runs from the real process entry and would read the real %APPDATA%.
  - lib/main.dart:7 (`main()`): process entry point, same reason.
  - The Directory.current fallback in bootstrap.dart:14 sits on a covered line but is not exercised (it would write into the repo).
- Evidence (verifier, focustrack.exe stopped first, Flutter at C:\src\flutter\bin):
  - `scripts/verify.ps1 -E2E -Build`: exit 0. Architecture guard passed; format 43 files, 0 changed; analyzer no issues; 94 tests passed, 1 skipped; 13 end-to-end journeys passed; Release build OK.
  - `flutter test --coverage --no-pub --concurrency=1`: exit 0 (+94 ~1).
  - `scripts/coverage.ps1 -Check`: exit 0, total 2102/2105 (99.9%), layer targets met.
  - Implementer fix round: the same test, coverage and `scripts/verify.ps1` commands exited 0.
  - Side effects checked: no focustrack-scenario-* or focustrack-appdata-* folders left; the real %APPDATA%\FocusTrack\focustrack.json hash and mtime unchanged.
- Reviewer: 0 blockers; 2 should-fix (stale line refs, failure-path cleanup) and nits fixed in the fix round; .vscode/ untracked and unrelated.
- Not verified / manual checks remaining:
  - Tray startup, close/minimize hide, popup placement, clipboard paste into another app, startup after sign-in, clean Windows PC.
  - Title-bar colour per mode, live light/dark switch, Win+M restore.
  - Responsive screenshots not refreshed (UI_SCREENSHOTS unset); the removed narrow branches are covered by overflow tests only, not visual inspection.
  - Real `main()` / `Platform.environment` path and the Directory.current fallback.
  - The rebuilt Release exe was built, not launched.
  - Text sizes above 125% are not tested.
