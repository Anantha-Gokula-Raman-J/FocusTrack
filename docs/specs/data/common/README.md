# data module spine
Source: lib/data/ | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
Local persistence: `FocusTrackStore` implements `ActivityRepository` over a single version-1 JSON file with serialized, backed-up, rollback-safe writes; `migrateLegacyData` copies Daymark data once. Contracts: storage.md, naming.md.

## Shared types
- `FocusTrackStore` — activity_store.dart:10; mutable `data` map (:13-21) with defaults `version 1`, empty `days`/`todos`, `intervalMinutes 60`, `nextPrompt now+1h`.
- On-disk schema v1: `days{yyyy-MM-dd: [{at, text}]}`, `todos[{text, done}]`, `intervalMinutes 1..1440`, `nextPrompt ISO`, optional `startupInitialized`.
- Files: `focustrack.json`, `.tmp` (write staging), `.bak` (previous primary), `.damaged-<ms>` (preserved corrupt input), `.migrating` (migration staging).

## Submodules
- `activity-store.md` — load/decode, change queue, commands, exports.
- `legacy-migration.md` — Daymark -> FocusTrack copy.

## Cross-module flows
- `bootstrap -> migrateLegacyData -> FocusTrackStore.load`
- `WorkspaceController.save -> FocusTrackStore.<command> -> change`

## Calls into
domain (entities, ReportFormatter, dayKey), `dart:io`, `dart:convert`.

## Compatibility rule
Mutable `data`, `days`, `todos`, `entries`, `change`, `json` remain public for legacy tests/fixtures only. Presentation and application must not use them (check-architecture.ps1 rejects `store.change|store.data|store.todos|store.days` there).
