# Tasks spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 (+ day-wise tasks, uncommitted) | Generated: 2026-12-01

## 1. Overview
To-do commands used by the dashboard TodoPanel and the popup TaskReview. Tasks belong to a day (`taskDays`); the controller only reads and edits today's list. Items are `{text, done, carriedFrom?}` addressed by list index (no stable IDs). Contract: prompts.md (tasks paragraph), storage.md (rollover).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| today / todayTasks | workspace_controller.dart:31-34 | Today's day key and unmodifiable task list for the views |
| addTask | workspace_controller.dart:337-341 | Add a trimmed task from the `task` input to today |
| setTaskDone | workspace_controller.dart:345-355 | Check/uncheck in today's list (dashboard and popup); refused if the shown day/item changed |
| removeTask | workspace_controller.dart:357-360 | Delete from today's list after dashboard confirmation; refused if the shown day/item changed |
| _stillShown | workspace_controller.dart:362-372 | Guard: captured day == today and the item at index has the captured text, else `error = TaskListChanged.message` |

## 3. Data Flows
- Read: `TodoPanel / TaskReview / OverviewView -> todayTasks -> ActivityRepository.tasksForDay(today)`
- Add: `TodoPanel submit/button -> addTask -> save -> ActivityRepository.addTask -> FocusTrackStore.change -> task.clear`
- Complete: `TodoPanel/TaskReview checkbox (day + item captured at render) -> setTaskDone(day, index, item, done) -> _stillShown -> save -> ActivityRepository.setTaskDone(expectedText) -> FocusTrackStore.change (re-checks text inside the write)`
- Delete: `TodoPanel.deleteTask (day + item captured before the dialog; dialog shows the captured text) -> removeTask(day, index, item) -> _stillShown -> save -> ActivityRepository.removeTask(expectedText) -> FocusTrackStore.change`
- Carry-over: see prompt-workflow.md (startDayIfNeeded -> startDay / rollover).

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| todayTasks | Snapshot of `tasksForDay(dayKey(DateTime.now()))` | none |
| addTask | Ignores empty input silently; clears input only on success | none (reads `task.text`) |
| setTaskDone | Persists immediately unless the list changed | day: String, index: int, expected: TodoItem, done: bool |
| removeTask | Persists immediately unless the list changed | day: String, index: int, expected: TodoItem |

## 5. Edge Cases
- Empty input -> no-op in the controller; the repository also throws ArgumentError.
- Save failure -> input kept, `error` set, list rolled back by the store.
- Any command while `busy` -> save returns false, nothing happens; the UI disables buttons while busy.
- Earlier days are read-only: only finished tasks remain there after rollover.
- Carried tasks show "from <date>" (minimal label until the Part C redesign).
- Index-based identity: reorder or sync would need stable IDs plus a migration (decision 0001). Rollover only appends to today, but a midnight rollover changes which list is "today", so views capture the day and item text when shown: a command whose day is no longer today, or whose index now holds different text, is refused with "Today’s list changed before this could be applied…" and nothing is written (controller check plus the same check inside the store write, which closes the race with a queued rollover). Duplicate texts at the same index are treated as the same task.
- The popup can only complete tasks, never delete.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | addTask, setTaskDone, removeTask |
| 2026-12-01 | uncommitted | Commands and views target today's list; todayTasks getter | today, todayTasks, addTask, setTaskDone, removeTask |
| 2026-12-02 | uncommitted | Review round 2: setTaskDone/removeTask take the shown day and item; refused with TaskListChanged instead of acting on a different task | setTaskDone, removeTask, _stillShown |
| 2026-12-02 | uncommitted | Line refs refreshed (dashboard getters inserted above); task progress for the views now comes from `progressOn`/`todayProgress` (navigation-reports.md, domain/day-stats.md) | today, addTask, setTaskDone, removeTask, _stillShown |
| 2026-12-02 | uncommitted | Line refs refreshed after the theme change shifted workspace_controller.dart | (refs only) |
