# FocusTrack spec index (read this first)
Commit: 2cc34a8 (+ uncommitted working tree) | Generated: 2026-12-02 | Builder: project-spec-builder

## How to use these specs
1. Read this file and pick the module(s) for your task from the task lookup below.
2. Open the module spine `<module>/common/README.md` (responsibility, shared types, cross-module flows).
3. Open the submodule spec and read its **Entry Points** and **Data Flows** first.
4. Read source only for the methods those sections name, by line range (`sed -n 'A,Bp'` / Read with offset+limit). Never read whole source files to "get oriented".
5. Behavior contracts (what must stay true) live in the flat contract files listed under *Contracts*; module specs describe how the code currently implements them. If they disagree, the contract wins and the module spec is stale or the code has a bug.
6. When a change affects a spec: update its affected sections and append a History row in the same change.

## Contracts (requirement layer, pre-existing)
README.md (reading order) · product.md · architecture.md (layer rules, task→source→test map) · edge-cases.md · verification.md · features.md · prompts.md · settings.md · reports.md · storage.md · windows.md · ui.md · release.md · naming.md · publication.md

## Modules and submodules
| Module | Path | Submodule specs | Keywords |
| --- | --- | --- | --- |
| app | `app/` | `bootstrap.md` | startup, data root, migration call, fatal load page, theme, MaterialApp, FocusPalette, dark theme, themeMode notifier |
| application | `application/` | `prompt-workflow.md`, `tasks.md`, `preferences.md`, `navigation-reports.md` | carry-over rollover, start of day, dayStartedOn, TaskListChanged, WorkspaceController, timer, popup, logNote, busy/save guard, interval, startup, clipboard, selected day |
| domain | `domain/` | `entities-contract.md`, `report-formatter.md`, `day-stats.md` | ActivityEntry, TodoItem, ActivityRepository, ReportFormatter, dayKey, timeLabel, TaskProgress, weekOf, monthGrid, heatLevel, gaps, check-in fraction |
| data | `data/` | `activity-store.md`, `legacy-migration.md` | taskDays, rollover, startDay, _backUp, FocusTrackStore, JSON v1, serialized writes, .tmp/.bak, corruption recovery, Daymark migration |
| platform | `platform/` | `windows-channel.md`, `windows-runner.md` | focustrack/windows MethodChannel, DesktopEvent, tray, popup placement, registry startup, mutex |
| presentation | `presentation/` | `workspace-shell.md`, `overview-todo.md`, `popup.md`, `reports-view.md`, `preferences-view.md` | Home shell, sidebar, dashboard, composer, todo panel, ActivityPrompt, TaskReview, search, copy buttons, interval presets, glance_widgets, week_strip, month_heatmap, day_summary, day_timeline, popup_preview, motion (PulseDot, HoverHighlight, ProgressBar), snackbar placement |
| tooling | `tooling/` | `verification-scripts.md`, `packaging.md` | verify.ps1 (-E2E), e2e.ps1, coverage.ps1, integration_test/app_e2e_test.dart, flutter-environment.ps1, analyze.ps1, check-architecture.ps1, context.ps1, package-windows.ps1, SHA256SUMS, demo-video.ps1, demo_video_test.dart, screenshot_support.dart |

## Task → spec lookup
- log activity, popup, reminder, timer, skip, Done, tray Log now → `application/prompt-workflow.md`, `presentation/popup.md`, `platform/windows-channel.md`; contract `prompts.md`
- carry-over, start of day, once-per-day dashboard, rollover, list changed refusal → `application/prompt-workflow.md`, `application/tasks.md`, `data/activity-store.md`, `domain/entities-contract.md`; contract `prompts.md`, `storage.md`
- todo, checklist, task add/complete/delete → `application/tasks.md`, `presentation/overview-todo.md`, `presentation/popup.md`
- interval, presets, custom minutes, startup toggle → `application/preferences.md`, `presentation/preferences-view.md`; contract `settings.md`
- reports, copy text/bullets/JSON, search, date picker → `application/navigation-reports.md`, `presentation/reports-view.md`, `domain/report-formatter.md`; contract `reports.md`
- JSON schema, backup, corrupt file, write failure, rollback → `data/activity-store.md`; contract `storage.md`
- Daymark upgrade, legacy data/mutex/registry → `data/legacy-migration.md`, `platform/windows-runner.md`; contract `naming.md`
- boot failure, data path → `app/bootstrap.md`; contract `ui.md`
- theme, dark mode, appearance, dark theme, Light / Dark / System default, palette, title bar colour → `app/common/README.md`, `presentation/preferences-view.md`, `application/preferences.md`, `platform/windows-runner.md`; contract `ui.md`, `settings.md`, `windows.md`
- snackbar covering Log now, notification placement → `presentation/workspace-shell.md`
- tray, close/minimize, window placement, DPI, single instance → `platform/windows-runner.md`; contract `windows.md`
- layout, narrow mode, navigation pages → `presentation/workspace-shell.md`; contract `ui.md`
- heatmap, week strip, glance rings, day summary, preset cards, popup chips, timeline gaps, motion/animation → `domain/day-stats.md` + the matching presentation spec; contract `ui.md`
- e2e, integration tests, coverage, `verify.ps1 -E2E` → `tooling/verification-scripts.md`; evidence `integration_test/app_e2e_test.dart`, `test/journeys_test.dart`, `test/app_test.dart`; contract `verification.md`
- verify, analyze, tests, toolchain crash -1073741816 → `tooling/verification-scripts.md`; contract `verification.md`
- build, package ZIP, release version → `tooling/packaging.md`; contract `release.md`
- demo video, README video/GIF, screenshots, neutral data path → `tooling/verification-scripts.md` (scripts/demo-video.ps1, test/demo_video_test.dart, test/support/screenshot_support.dart)
- new layer / moving files → every `common/README.md` + `architecture.md`; decision `../decisions/0001-layered-architecture.md`

## Cross-module spine
`main -> bootstrap -> FocusTrackStore.load -> FocusTrackApp -> Home(_HomeState) -> WorkspaceController -> {ActivityRepository (FocusTrackStore), WindowsDesktop -> focustrack/windows -> FlutterWindow (C++)}`
Dependencies: presentation -> application -> domain; application -> platform; data -> domain; app composes all.

## Unresolved / not traced
- Hidden first show on `--startup` and window creation sizing in `windows/runner/win32_window.cpp` (Flutter template code) — not traced.
- `.metadata`/generated Flutter plugin registrant — framework generated, not specced.

## History
| Date | Commit | Change |
| --- | --- | --- |
| 2026-12-02 | uncommitted | domain/day-stats.md added (module table, task lookup row for the rich dashboard widgets) |
| 2026-12-02 | uncommitted | Spec sync: module keywords list every new file (glance_widgets, week_strip, month_heatmap, day_summary, day_timeline, popup_preview, motion, e2e/coverage scripts, integration_test); task lookup rows for carry-over / start of day, heatmap / week strip, e2e / coverage, snackbar placement |
| 2026-12-02 | uncommitted | Packaging and runner rows: new app icon (make-icon.ps1), crisp tray icon, version 1.3.0+6 |
| 2026-12-02 | uncommitted | Theme choice and wide Preferences: task lookup row for dark theme / title bar; app keywords FocusPalette, themeMode |
| 2026-12-02 | uncommitted | Spec sync (round 2): task lookup keywords "theme / dark mode / appearance"; theme dropped from the boot failure row; presentation History rows for the palette swap |
| 2026-12-02 | uncommitted | Task lookup row "demo video" (demo-video.ps1, demo_video_test.dart, screenshot_support.dart); tooling keywords |
