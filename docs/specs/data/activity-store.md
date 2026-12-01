# Activity store spec
Source: lib/data/activity_store.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
JSON v1 persistence behind `ActivityRepository`. Every mutation goes through `change`, which serializes writes, stages to `.tmp`, backs up the primary to `.bak`, renames, and restores in-memory state on failure. Contract: storage.md, edge-cases.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| load | activity_store.dart:58-77 | Read primary; on corruption preserve it and recover `.bak` |
| _decode | activity_store.dart:79-104 | Validate version/container/interval/entries/todos |
| change | activity_store.dart:106-126 | Serialized atomic write with rollback |
| log | activity_store.dart:128-138 | Append activity; optional atomic reschedule |
| scheduleNext | activity_store.dart:140-142 | nextPrompt = now + interval |
| setInterval | activity_store.dart:143-151 | Validate 1..1440, store interval and nextPrompt together |
| addTask / setTaskDone / removeTask | activity_store.dart:47-56 | Task commands |
| markStartupInitialized | activity_store.dart:45-46 | Persist first-run startup flag |
| activitiesForDay / tasks | activity_store.dart:37-43 | Typed unmodifiable reads |
| dailyText / dailyBullets / dailyJson | activity_store.dart:153-155 | Delegate to ReportFormatter |
| path / directoryPath / json | activity_store.dart:30-35 | File path, folder, pretty JSON |

## 3. Data Flows
- Load ok: `bootstrap -> load -> directory.create -> File.readAsString -> _decode -> data`
- Load corrupt with backup: `load -> _decode (throws) -> File.copy(.damaged-<ms>) -> _decode(.bak) -> recoveryMessage`
- Load corrupt without backup: `load -> _decode (throws) -> File.copy(.damaged-<ms>) -> throw FormatException`
- Write: `<command> -> change -> _pending.then -> snapshot jsonEncode(data) -> update() -> .tmp writeAsString(flush) -> copy primary to .bak -> rename .tmp to primary`
- Write failure: `change -> catch -> data = jsonDecode(snapshot) -> rethrow` (queue continues: `_pending` swallows the error)
- Popup log: `WorkspaceController.logNote -> log(reschedule: true) -> change (entry + nextPrompt in one write)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| load | Creates the directory; missing file keeps defaults | none |
| change | All writes; returns this write's future | update: void Function() |
| log | Throws ArgumentError on empty trimmed text | text, at?: DateTime, reschedule: bool |
| scheduleNext | Reschedule without logging | none |
| setInterval | Throws ArgumentError outside 1..1440 | minutes: int |
| addTask | Throws ArgumentError on empty | text: String |
| setTaskDone | Index-based | index: int, done: bool |
| removeTask | Index-based | index: int |
| markStartupInitialized | Sets `startupInitialized: true` | none |
| activitiesForDay | Unmodifiable ActivityEntry list | day: String |
| dailyText / dailyBullets / dailyJson | Report strings | day: String |

## 5. Edge Cases
- Missing `intervalMinutes` -> 60 (legacy data) (:85-89); non-int or out of range -> FormatException.
- Wrong version, non-map `days`, non-list `todos`, bad timestamps, non-string text, non-bool done -> FormatException -> corruption path.
- Corrupt primary is always copied before recovery; data is never silently replaced; no valid backup -> visible failure.
- Concurrent commands are queued (`_pending`), so entries are not lost (test: 'Concurrent requests are serialized…').
- A failed write restores the snapshot and rethrows; later writes still run.
- `.bak` holds only the previous primary; power-loss durability is not validated.
- Not a cross-process database: native single-instance mutex is what prevents concurrent writers.
- `setTaskDone/removeTask` with a bad index throw inside `change` -> rollback + error.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | load, _decode, change, log, scheduleNext, setInterval, task commands, exports |
