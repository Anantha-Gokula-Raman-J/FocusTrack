# Entities and repository contract spec
Source: lib/domain/activity_entry.dart, lib/domain/todo_item.dart, lib/domain/activity_repository.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Immutable snapshots handed to the UI and the only storage interface the application layer may use. Contract: storage.md, architecture.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| ActivityEntry.fromJson / toJson | activity_entry.dart:5, :9 | Map `{at: ISO, text}` ⇄ value |
| TodoItem.fromJson / toJson | todo_item.dart:9-18 | Map `{text, done, carriedFrom?}` ⇄ value; `carriedFrom` omitted when null |
| ActivityRepository reads | activity_repository.dart:20-40 | activitiesForDay, tasksForDay, taskDays, activityDays, nextPrompt, intervalMinutes, interval, startupInitialized, dayStartedOn, themeMode (ThemeChoice), recoveryMessage, path, directoryPath |
| ActivityRepository commands | activity_repository.dart:41-68 | markStartupInitialized, log, addTask/setTaskDone/removeTask (today, `now?`; setTaskDone/removeTask take `expectedText?`), needsRollover, rollover, startDay, scheduleNext, setInterval, setThemeMode |
| TaskListChanged | activity_repository.dart:9-16 | Exception (with user-facing `message`) when a task command's expected item is no longer at its index |
| ActivityRepository exports | activity_repository.dart:69-71 | dailyText, dailyBullets, dailyJson |

## 3. Data Flows
- Read for UI: `FocusTrackStore.activitiesForDay -> ActivityEntry.fromJson` (unmodifiable list)
- Write: `FocusTrackStore.log -> ActivityEntry.toJson -> data['days'][day]`
- Tasks: `FocusTrackStore.addTask -> TodoItem.toJson -> data[taskDays][today]`; `FocusTrackStore.tasksForDay -> TodoItem.fromJson`
- Start of day: `WorkspaceController.startDayIfNeeded -> ActivityRepository.startDay(now)` (rollover + dayStartedOn + nextPrompt, one write)

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| ActivityEntry.fromJson | Parse a stored entry | Map<String, dynamic> |
| ActivityEntry.toJson | Serialize with `toIso8601String` | none |
| TodoItem.fromJson | Parse a stored task | Map<String, dynamic> |
| TodoItem.toJson | Serialize | none |
| ActivityRepository.log | Append an activity; optionally reschedule atomically | text, at?, reschedule |
| ActivityRepository.tasksForDay | Unmodifiable task snapshot for a day | day: String |
| ActivityRepository.startDay | Atomic rollover + dayStartedOn + nextPrompt | now: DateTime |
| ThemeChoice (theme_choice.dart, exported by activity_repository.dart) | system, light or dark; `parse` reads absent/unknown values as system | value: Object? |
| ActivityRepository.rollover / needsRollover | Move unfinished earlier tasks and legacy todos into today / check whether needed | now: DateTime |

## 5. Edge Cases
- Lists returned are unmodifiable snapshots; mutating them throws.
- Timestamps are local (no UTC conversion); day grouping uses the local date.
- Adding a repository member requires implementing it in FocusTrackStore and any test fakes.
- `TodoItem.carriedFrom` is the first day the task was planned on; carrying again never overwrites it.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | ActivityEntry, TodoItem, ActivityRepository |
| 2026-12-01 | uncommitted | Day-wise tasks: TodoItem.carriedFrom; repository tasksForDay/taskDays/dayStartedOn/needsRollover/rollover/startDay replace global `tasks` | TodoItem, ActivityRepository |
| 2026-12-02 | uncommitted | TaskListChanged; setTaskDone/removeTask accept `expectedText` and refuse a changed list | ActivityRepository, TaskListChanged |
| 2026-12-02 | uncommitted | ThemeChoice enum (new lib/domain/theme_choice.dart); repository themeMode read and setThemeMode command | ThemeChoice, ActivityRepository |
