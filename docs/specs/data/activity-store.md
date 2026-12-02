# Activity store spec
Source: lib/data/activity_store.dart | Language: Dart | Commit: 2cc34a8 (+ day-wise tasks, uncommitted) | Generated: 2026-12-01

## 1. Overview
JSON v1 persistence behind `ActivityRepository`. Every mutation goes through `change`, which serializes writes, stages to `.tmp`, backs up the primary to `.bak`, renames, and restores in-memory state on failure. Tasks are stored per day in the additive `taskDays` map; `todos` is the legacy global list, kept only so older data migrates. Contract: storage.md, edge-cases.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| load | activity_store.dart:164-183 | Read primary; on corruption preserve it and recover `.bak` (read-only: never rolls over) |
| _decode | activity_store.dart:185-241 | Validate version/container/interval/entries/todos, optional taskDays and dayStartedOn |
| change | activity_store.dart:243-268 | Serialized atomic write with rollback |
| _backUp | activity_store.dart:270-277 | Best-effort `.bak`: rewrites the primary's bytes (never inherits read-only); a failure keeps the older `.bak` and the save continues |
| log | activity_store.dart:279-289 | Append activity; optional atomic reschedule |
| scheduleNext | activity_store.dart:291-293 | nextPrompt = now + interval |
| setInterval | activity_store.dart:294-303 | Validate 1..1440, store interval and nextPrompt together |
| tasksForDay / taskDays / dayStartedOn | activity_store.dart:42-49 | Typed unmodifiable day task list, task day keys, start-of-day marker |
| addTask / setTaskDone / removeTask / _checkedList | activity_store.dart:65-107 | Task commands on today's list (`now` override for tests); with `expectedText` the item at index must still have that text, checked inside the write |
| needsRollover | activity_store.dart:109-120 | Legacy todos present or an earlier day has unfinished tasks |
| rollover / startDay / _rollover | activity_store.dart:121-161 | Move unfinished tasks into today; startDay also records the day and reschedules, in one write |
| markStartupInitialized | activity_store.dart:53-54 | Persist first-run startup flag |
| themeMode / setThemeMode | activity_store.dart:52, :305-306 | Tolerant read of the optional `themeMode` key (ThemeChoice.parse: absent, unknown or non-string -> system); write `mode.name` through `change` |
| activitiesForDay | activity_store.dart:38-41 | Typed unmodifiable reads |
| dailyText / dailyBullets / dailyJson | activity_store.dart:308-310 | Delegate to ReportFormatter |

## 3. Data Flows
- Load ok: `bootstrap -> load -> directory.create -> File.readAsString -> _decode -> data`
- Load corrupt with backup: `load -> _decode (throws) -> File.copy(.damaged-<ms>) -> _decode(.bak) -> recoveryMessage`
- Load corrupt without backup: `load -> _decode (throws) -> File.copy(.damaged-<ms>) -> throw FormatException`
- Write: `<command> -> change -> _pending.then -> snapshot jsonEncode(data) -> update() -> .tmp writeAsString(flush) -> _backUp (primary bytes -> .bak, best effort) -> rename .tmp to primary`
- Write failure: `change -> catch -> data = jsonDecode(snapshot) -> rethrow` (queue continues: `_pending` swallows the error)
- Popup log: `WorkspaceController.logNote -> log(reschedule: true) -> change (entry + nextPrompt in one write)`
- Start of day: `WorkspaceController.startDayIfNeeded -> startDay(now) -> change(_rollover + dayStartedOn + nextPrompt)`
- Theme: `WorkspaceController.setThemeMode -> setThemeMode(mode) -> change(themeMode = mode.name)` (failure restores the snapshot, so the previous value stays)
- Silent rollover: `WorkspaceController.startDayIfNeeded (day already started or popup open) -> needsRollover -> _rolloverInBackground -> rollover(now) -> change(_rollover)` (not via WorkspaceController.save; queued with user writes)
- Rollover algorithm (`_rollover`): legacy `todos` (all items, done state kept, carriedFrom null = origin unknown) first, then each day key < today in ascending order: unfinished items get `carriedFrom ??= day` and move, finished items stay; emptied days are removed; moved items are appended after today's existing items; `todos` is set to `[]`. Days after today are untouched.

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| load | Creates the directory; missing file keeps defaults; never mutates beyond decode | none |
| change | All writes; returns this write's future | update: void Function() |
| log | Throws ArgumentError on empty trimmed text | text, at?: DateTime, reschedule: bool |
| scheduleNext | Reschedule without logging | none |
| setInterval | Throws ArgumentError outside 1..1440 | minutes: int |
| tasksForDay | Unmodifiable TodoItem list, empty when the day has none | day: String |
| addTask | Throws ArgumentError on empty; appends to today's list | text: String, now?: DateTime |
| setTaskDone | Index into today's list; missing list -> RangeError; text mismatch with `expectedText` -> TaskListChanged; both roll back | index: int, done: bool, now?: DateTime, expectedText?: String |
| removeTask | Index into today's list; drops the day key when emptied; `expectedText` guard as setTaskDone | index: int, now?: DateTime, expectedText?: String |
| needsRollover | Pure check, no write | now: DateTime |
| rollover | One write; idempotent | now: DateTime |
| startDay | One write: rollover, `dayStartedOn = dayKey(now)`, `nextPrompt = now + interval` | now: DateTime |
| markStartupInitialized | Sets `startupInitialized: true` | none |
| setThemeMode | Sets `themeMode` to "system", "light" or "dark" | mode: ThemeChoice |
| activitiesForDay | Unmodifiable ActivityEntry list | day: String |
| dailyText / dailyBullets / dailyJson | Report strings | day: String |

## 5. Edge Cases
- Missing `intervalMinutes` -> 60 (legacy data); non-int or out of range -> FormatException.
- `themeMode` (additive v1 key) is never validated by `_decode` and never fails a load: absent or invalid values read as system, and the raw value is kept so a newer version's value survives a rewrite.
- Wrong version, non-map `days`, non-list `todos`, bad timestamps, non-string text, non-bool done -> FormatException -> corruption path.
- `taskDays` absent -> accepted (all pre-change files). Present but not a map, a key not `yyyy-MM-dd`, a non-list value, an item without string text / bool done, or a `carriedFrom` that is not a `yyyy-MM-dd` string -> FormatException. `dayStartedOn` not a `yyyy-MM-dd` string -> FormatException.
- Rollover is idempotent (second run leaves the JSON byte-identical) and never deletes finished tasks; an already-carried task keeps its first origin.
- startDay failure rolls back taskDays, todos, dayStartedOn and nextPrompt together.
- Task writes rebuild the day list as `List<dynamic>` so typed in-memory fixtures can be appended to.
- Corrupt primary is always copied before recovery; data is never silently replaced; no valid backup -> visible failure.
- Concurrent commands are queued (`_pending`), so entries are not lost (test: 'Concurrent requests are serialized…').
- A failed write restores the snapshot and rethrows; later writes still run.
- `.bak` holds only the previous primary; power-loss durability is not validated.
- Read-only primary: the rename fails, the snapshot is restored and the error shown; once the attribute is cleared the next save succeeds. Before 2026-12-02 the backup used `File.copy`, which carried the read-only attribute to `.bak` and made every later save fail (found by the end-to-end test; regression test 'A read-only data file fails visibly; clearing it lets the retry save' in widget_test.dart, Windows only). A read-only `.bak` never blocks saving.
- Not a cross-process database: native single-instance mutex is what prevents concurrent writers.
- `setTaskDone/removeTask` with a bad index throw inside `change` -> rollback + error.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | load, _decode, change, log, scheduleNext, setInterval, task commands, exports |
| 2026-12-01 | uncommitted | Day-wise tasks (`taskDays`), `dayStartedOn`, rollover and atomic startDay; `tasks` replaced by `tasksForDay` | _decode, tasksForDay, taskDays, dayStartedOn, addTask, setTaskDone, removeTask, needsRollover, rollover, startDay |
| 2026-12-02 | uncommitted | setTaskDone/removeTask `expectedText` guard (TaskListChanged) inside the write | setTaskDone, removeTask, _checkedList |
| 2026-12-02 | uncommitted | Round 4 (E2E and coverage): backup via `_backUp` (bytes, best effort) instead of `File.copy`; fixes saves failing forever after a read-only primary | change, _backUp |
| 2026-12-02 | uncommitted | Optional `themeMode` key: tolerant themeMode getter and setThemeMode via change | themeMode, setThemeMode, _decode (comment only) |
