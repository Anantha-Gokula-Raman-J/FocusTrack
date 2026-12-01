# Bootstrap spec
Source: lib/app/bootstrap.dart, lib/app/focustrack_app.dart, lib/main.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Starts Flutter, chooses `%APPDATA%\FocusTrack` (or the working directory when APPDATA is absent), migrates Daymark data, loads JSON, and renders either the fatal "Unable to load your data" page or the workspace. Depends on data and presentation. Contracts: storage.md, naming.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| main | lib/main.dart:7 | Process entry; delegates to bootstrap |
| bootstrap | lib/app/bootstrap.dart:9-24 | Resolve data dir, migrate, load, runApp |
| FocusTrackApp.build | lib/app/focustrack_app.dart:13 | Fatal page when `failure != null` (line 18), else `Home(store)` |

## 3. Data Flows
- Normal launch: `main -> bootstrap -> migrateLegacyData -> FocusTrackStore.load -> FocusTrackApp.build -> Home`
- Load failure: `bootstrap -> FocusTrackStore.load (throws) -> failure = 'Unable to load your data. …' -> FocusTrackApp.build (fatal page)`
- Backup recovery: `bootstrap -> FocusTrackStore.load (sets recoveryMessage) -> Home -> WorkspaceController.initialize (post-frame message)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| main | Flutter entry, returns the bootstrap future | none |
| bootstrap | Builds store and app; catches migration/load errors into `failure` | env APPDATA |
| FocusTrackApp.build | Chooses fatal page vs Home | store: FocusTrackStore, failure: String? |

## 5. Edge Cases
- APPDATA missing -> uses Directory.current (bootstrap.dart:11-13).
- Migration or load throws -> app still starts with a visible failure page; no data is replaced (bootstrap.dart:17-22).
- The data dir is joined with a hard-coded `\\` (bootstrap.dart:14) while the store uses Platform.pathSeparator: Windows-only assumption.
- Fatal page visibility under a hidden `--startup` launch is a manual check (storage.md).
- main.dart must stay a tiny entrypoint (<30 lines, no class/Widget/Timer) — enforced by scripts/check-architecture.ps1.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | main, bootstrap, FocusTrackApp.build |
