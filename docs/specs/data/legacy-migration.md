# Legacy migration spec
Source: lib/data/legacy_migration.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
One-way, copy-only upgrade from `%APPDATA%\Daymark\daymark.json` to `%APPDATA%\FocusTrack\focustrack.json`. Former-name literals are allowed here by naming.md. Contract: storage.md (Migration), naming.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| migrateLegacyData | legacy_migration.dart:5-22 | First launch after upgrade from Daymark |

## 3. Data Flows
- Migrate: `bootstrap -> migrateLegacyData -> (skip if FocusTrack primary exists or Daymark primary absent) -> destination.create -> copy daymark.json.bak to focustrack.json.bak -> copy daymark.json to focustrack.json.migrating -> rename to focustrack.json`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| migrateLegacyData | Idempotent copy; never deletes originals | root: Directory (APPDATA) |

## 5. Edge Cases
- FocusTrack primary present -> no-op; never overwrites current data.
- Interrupted migration -> `.migrating` left behind; primary absent so a retry redoes it (primary copied last).
- Backup is copied before the primary so recovery works after migration.
- Exceptions propagate to bootstrap -> fatal load page.
- Test: 'FocusTrack migration preserves original notes and never overwrites new data' (test/widget_test.dart:73).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | migrateLegacyData |
