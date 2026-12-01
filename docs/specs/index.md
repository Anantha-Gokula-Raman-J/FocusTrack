# FocusTrack spec index (read this first)
Commit: 2cc34a8 | Generated: 2026-12-01 | Builder: project-spec-builder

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
| app | `app/` | `bootstrap.md` | startup, data root, migration call, fatal load page, theme, MaterialApp |
| application | `application/` | `prompt-workflow.md`, `tasks.md`, `preferences.md`, `navigation-reports.md` | WorkspaceController, timer, popup, logNote, busy/save guard, interval, startup, clipboard, selected day |
| domain | `domain/` | `entities-contract.md`, `report-formatter.md` | ActivityEntry, TodoItem, ActivityRepository, ReportFormatter, dayKey, timeLabel |
| data | `data/` | `activity-store.md`, `legacy-migration.md` | FocusTrackStore, JSON v1, serialized writes, .tmp/.bak, corruption recovery, Daymark migration |
| platform | `platform/` | `windows-channel.md`, `windows-runner.md` | focustrack/windows MethodChannel, DesktopEvent, tray, popup placement, registry startup, mutex |
| presentation | `presentation/` | `workspace-shell.md`, `overview-todo.md`, `popup.md`, `reports-view.md`, `preferences-view.md` | Home shell, sidebar, dashboard, composer, todo panel, ActivityPrompt, TaskReview, search, copy buttons, interval presets |
| tooling | `tooling/` | `verification-scripts.md`, `packaging.md` | verify.ps1, analyze.ps1, check-architecture.ps1, context.ps1, package-windows.ps1, SHA256SUMS |

## Task → spec lookup
- log activity, popup, reminder, timer, skip, Done, tray Log now → `application/prompt-workflow.md`, `presentation/popup.md`, `platform/windows-channel.md`; contract `prompts.md`
- todo, checklist, task add/complete/delete → `application/tasks.md`, `presentation/overview-todo.md`, `presentation/popup.md`
- interval, presets, custom minutes, startup toggle → `application/preferences.md`, `presentation/preferences-view.md`; contract `settings.md`
- reports, copy text/bullets/JSON, search, date picker → `application/navigation-reports.md`, `presentation/reports-view.md`, `domain/report-formatter.md`; contract `reports.md`
- JSON schema, backup, corrupt file, write failure, rollback → `data/activity-store.md`; contract `storage.md`
- Daymark upgrade, legacy data/mutex/registry → `data/legacy-migration.md`, `platform/windows-runner.md`; contract `naming.md`
- boot failure, data path, theme → `app/bootstrap.md`; contract `ui.md`
- tray, close/minimize, window placement, DPI, single instance → `platform/windows-runner.md`; contract `windows.md`
- layout, narrow mode, navigation pages → `presentation/workspace-shell.md`; contract `ui.md`
- verify, analyze, tests, toolchain crash -1073741816 → `tooling/verification-scripts.md`; contract `verification.md`
- build, package ZIP, release version → `tooling/packaging.md`; contract `release.md`
- new layer / moving files → every `common/README.md` + `architecture.md`; decision `../decisions/0001-layered-architecture.md`

## Cross-module spine
`main -> bootstrap -> FocusTrackStore.load -> FocusTrackApp -> Home(_HomeState) -> WorkspaceController -> {ActivityRepository (FocusTrackStore), WindowsDesktop -> focustrack/windows -> FlutterWindow (C++)}`
Dependencies: presentation -> application -> domain; application -> platform; data -> domain; app composes all.

## Unresolved / not traced
- Hidden first show on `--startup` and window creation sizing in `windows/runner/win32_window.cpp` (Flutter template code) — not traced.
- `.metadata`/generated Flutter plugin registrant — framework generated, not specced.
