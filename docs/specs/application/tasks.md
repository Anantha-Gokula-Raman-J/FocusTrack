# Tasks spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
To-do commands used by the dashboard TodoPanel and the popup TaskReview. Tasks are `{text, done}` addressed by list index (no stable IDs). Contract: prompts.md (tasks paragraph).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| addTask | workspace_controller.dart:174-178 | Add a trimmed task from the `task` input |
| setTaskDone | workspace_controller.dart:180-182 | Check/uncheck (dashboard and popup) |
| removeTask | workspace_controller.dart:184-186 | Delete after dashboard confirmation |

## 3. Data Flows
- Add: `TodoPanel submit/button -> addTask -> save -> ActivityRepository.addTask -> FocusTrackStore.change -> task.clear`
- Complete: `TodoPanel/TaskReview checkbox -> setTaskDone -> save -> ActivityRepository.setTaskDone -> FocusTrackStore.change`
- Delete: `TodoPanel.deleteTask (confirm dialog) -> removeTask -> save -> ActivityRepository.removeTask -> FocusTrackStore.change`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| addTask | Ignores empty input silently; clears input only on success | none (reads `task.text`) |
| setTaskDone | Persists immediately | index: int, done: bool |
| removeTask | Persists immediately | index: int |

## 5. Edge Cases
- Empty input -> no-op in the controller (:175); the repository also throws ArgumentError.
- Save failure -> input kept, `error` set, list rolled back by the store.
- Any command while `busy` -> save returns false, nothing happens; the UI disables buttons while busy.
- Index-based identity: reorder or sync would need stable IDs plus a migration (decision 0001).
- The popup can only complete tasks, never delete.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | addTask, setTaskDone, removeTask |
