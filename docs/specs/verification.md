# Verification and release

Use Flutter on PATH, FLUTTER_ROOT, or -FlutterSdk. The standard Windows package cache is %LOCALAPPDATA%/Pub/Cache. The verification script uses work/temp for TEMP/TMP.

Required for architecture changes:
- Static analysis of lib and test.
- Full Flutter test suite with --no-pub --concurrency=1.
- Windows Release build when native/startup/entrypoint integration changes.
- Inspect responsive screenshots for any changed visual structure.
- Verify compatibility imports and persisted JSON remain stable.

The environment can intermittently abort Dart/Flutter with invalid-handle exit -1073741816. An empty log is not a pass. Retry with diagnostics; scripts/analyze.ps1 uses the JIT analysis server when necessary. Native CMake/MSBuild can drive the generated Flutter build if the parent Flutter process fails.

Manual checks: tray startup, close/minimize hide, popup placement, clipboard paste into another app, startup after sign-in, clean Windows PC. Automated widget tests cannot establish these.
Release packaging: scripts/package-windows.ps1; use a fresh output directory. Validate SHA256SUMS after extracting the ZIP. Do not claim a rebuilt executable or clean-PC validation without evidence.

## Repeatable commands
- scripts/context.ps1 -Task reports (or another feature) prints required context.
- scripts/verify.ps1 runs boundaries, format check, analysis and all tests.
- scripts/verify.ps1 -UseJitAnalyzer uses the bounded JIT analyzer fallback.
- scripts/verify.ps1 -Build additionally builds the Windows release.
- scripts/verify.ps1 -E2E additionally runs scripts/e2e.ps1 (off by default).
- scripts/verify.ps1 -Diagnostics uses the expanded test reporter.
- scripts/e2e.ps1 runs integration_test/ on the Windows desktop embedder (`flutter test integration_test -d windows --no-pub`) with the same environment and -1073741816 retry rule. It first refuses to run while FocusTrack/Daymark holds its single-instance mutex, and when build/windows/x64/CMakeCache.txt pins CMAKE_INSTALL_PREFIX (the Debug test build would otherwise install over runner/Release, the folder the local launcher starts; reset with `cmake -U CMAKE_INSTALL_PREFIX -DFLUTTER_TARGET_PLATFORM=windows-x64 -S windows -B build/windows/x64`). The tests use temp data roots and mock the focustrack/windows channel: no registry, window or %APPDATA% access. The real Windows clipboard is used and restored.
- scripts/e2e.ps1 -Coverage also runs `flutter test --coverage --no-pub --concurrency=1` and prints line coverage per lib/ file via scripts/coverage.ps1 -Check (fails below 90% for domain/data/application, 80% for presentation).
- scripts/coverage.ps1 [-Lcov path] [-Check] prints the per-file table from coverage/lcov.info without an lcov tool; files no test loads are listed at 0.
- Set UI_SCREENSHOTS=1 before verification to refresh widget screenshots.

verify.ps1 retries only the known -1073741816 toolchain crash, at most three times; other failures stop immediately. Analysis fails on errors/warnings and incomplete output. Never infer success solely from a log containing an old passing run.

Manual build fallback after parent Flutter crashes:
Set the environment as above; run CMake with -S windows -B build/windows/x64 (never pass -DCMAKE_INSTALL_PREFIX: a pinned prefix makes later Debug builds install over runner/Release), then MSBuild build/windows/x64/INSTALL.vcxproj /p:Configuration=Release /p:Platform=x64. This still invokes Flutter assembly through the generated project. Require exit 0 and fresh release artifacts.

## Coverage map
| Invariant | Evidence |
| --- | --- |
| Midnight grouping/multiline data | widget_test.dart |
| Serialized writes, corrupt backup, migration, read-only primary then retry (backup never inherits read-only) | widget_test.dart |
| Custom/default interval persistence | widget_test.dart, interaction_test.dart |
| Log -> checklist; Skip; Done; tray-open command | interaction_test.dart |
| Responsive dashboard/popup at 125% | layout_test.dart |
| Bullet/text/JSON formats and empty exports | report_formatter_test.dart |
| Failed write retains note, rolls back deadline, retry works | workspace_controller_test.dart |
| Immutable typed task snapshots and persisted commands | workspace_controller_test.dart |
| Rollover moves unfinished tasks once from every earlier day, keeps first origin, finished stay, legacy todos -> today; startDay atomic | widget_test.dart, workspace_controller_test.dart, app_e2e_test.dart (journeys 1-2) |
| Start of day: dashboard opens once per day (no popup that tick), overdue reminder on a new day opens the dashboard, popup/busy postpone, retry without reopening | workspace_controller_test.dart, interaction_test.dart, app_e2e_test.dart |
| List-changed refusal (TaskListChanged): stale checkbox/delete changes nothing and shows its own message | workspace_controller_test.dart, app_test.dart |
| Days page tasks are read-only (no Checkbox, no Remove) | interaction_test.dart |
| Rich widgets: glance rings, week strip, month heatmap, day summary, preset cards, popup preview, task chips, gap markers, motion off under disableAnimations | day_stats_test.dart, interaction_test.dart, layout_test.dart, journeys_test.dart |
| Confirmation snackbar never covers rail Log now (1280x900 and 760x600); a new message replaces the old one | interaction_test.dart, journeys_test.dart |
| End-to-end journeys on the Windows embedder: new-day dashboard, tasks add/complete/delete, carried + legacy rollover, Daymark migration, overdue popup -> validate -> log -> checklist -> Done, Skip, tray logNow/skip/open/quit, glance ring, week strip, heatmap, copy buttons with search, Pick a date, presets/custom/startup success+failure/open folder, read-only write failure + retry, damaged file fatal page, backup recovery, timeline now marker, 760x600 + 125% | integration_test/app_e2e_test.dart (scripts/e2e.ps1) |
| loadApp (bootstrap), fatal page, WindowsDesktop method names and event mapping, date labels | app_test.dart |
| Delete confirmation, copy with search, Pick a date, Preferences folder/startup failure, recovery and startup-query messages, popup chip row (2-3 visible at 460x380 125%), empty checklist, timeline now marker after a later note | journeys_test.dart |
| User scenarios: Enter in the task field adds and saves the task; picking an earlier day in Recent days shows its summary/notes; read-only data file -> "Could not save" in the post-log checklist, clearing read-only lets the retry save; Tab focus outline on the ink Add button (2px marigold) and task checkbox (2.5px ink); Days summary and Appearance cards stay one row without overflow at 744/760/959/960/1184/1244 x600, text 1.0 and 1.25; launch through `bootstrap()` over a temp APPDATA | scenarios_test.dart |
| Day statistics incl. timelineNow | day_stats_test.dart |
| Theme mode: themeMode round trip, absent/invalid -> system (no load failure), failed write keeps the old mode | widget_test.dart "Theme mode round-trips…", "A failed theme write keeps the previous mode" |
| setThemeMode persists first then applies (notifier + native `theme`), failure/busy keep the mode, native failure ignored, start sends `theme` | workspace_controller_test.dart "Theme choice persists first…", "A failing native theme call…", "initialize on an already-started day does not open" |
| Appearance cards switch MaterialApp themeMode, selection follows the stored choice, locked file keeps it | interaction_test.dart "Appearance cards switch the app theme; a failed write keeps it" |
| Option/preset cards: visible keyboard focus (border +1px ink and outer ring, >= 3:1, no content shift), hover, busy = dimmed + Semantics enabled false, both themes | interaction_test.dart "Option cards show focus, hover and disabled states (light, dark)" |
| Preferences save failure (theme, interval, startup) announced once, inside the viewport at 760x600 | interaction_test.dart "A failed theme save is announced inside the 760x600 viewport"; workspace_controller_test.dart "Theme choice persists first…" |
| System default follows platformBrightness live | interaction_test.dart "System default follows the platform brightness live" |
| Preferences two columns at 1280/1920 (left Check-ins+Appearance, right startup/data/preview, 24px gap, version below), one column at 760x600 125%, both themes; dark render of Today, Days, Preferences, popup, checklist (UI_SCREENSHOTS: *-dark.png, preferences-1280/1920/760-*.png) | layout_test.dart "Preferences columns and pages render in the light/dark theme" |
| Dark saved to JSON (themeMode) and kept after a restart over the same root | app_e2e_test.dart "Appearance: Dark is saved, applied and kept after a restart" |
| Title bar colour per mode, live Windows light/dark switch (System default), explicit choice kept on Windows colour change, popup in dark, title-bar repaint on Windows 10 | manual (native runner) |
| Days search text and filter stay in agreement across page switches | interaction_test.dart "Days search keeps its text and filter after leaving the page" |
| Line coverage targets (domain/data/application >= 90%, presentation >= 80%) | scripts/coverage.ps1 -Check |
| Popup/tray open/start of day while frames are paused (Win+M minimized window) | workspace_controller_test.dart "popup and tray open still reach Windows when frames pause"; native restore from minimized: manual (Win+M, wait for check-in, tray click) |
| Windows placement/sign-in/clipboard paste into another app/clean PC | manual, not automated |

Use -Diagnostics on verify.ps1 for verbose Flutter test output; detailed logs help isolate host crashes.
