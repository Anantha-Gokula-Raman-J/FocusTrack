# Entities and repository contract spec
Source: lib/domain/activity_entry.dart, lib/domain/todo_item.dart, lib/domain/activity_repository.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Immutable snapshots handed to the UI and the only storage interface the application layer may use. Contract: storage.md, architecture.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| ActivityEntry.fromJson / toJson | activity_entry.dart:5, :9 | Map `{at: ISO, text}` ⇄ value |
| TodoItem.fromJson / toJson | todo_item.dart:5, :7 | Map `{text, done}` ⇄ value |
| ActivityRepository reads | activity_repository.dart:6-15 | activitiesForDay, tasks, activityDays, nextPrompt, intervalMinutes, interval, startupInitialized, recoveryMessage, path, directoryPath |
| ActivityRepository commands | activity_repository.dart:16-22 | markStartupInitialized, log, addTask, setTaskDone, removeTask, scheduleNext, setInterval |
| ActivityRepository exports | activity_repository.dart:23-25 | dailyText, dailyBullets, dailyJson |

## 3. Data Flows
- Read for UI: `FocusTrackStore.activitiesForDay -> ActivityEntry.fromJson` (unmodifiable list)
- Write: `FocusTrackStore.log -> ActivityEntry.toJson -> data['days'][day]`
- Tasks: `FocusTrackStore.addTask -> TodoItem.toJson`; `FocusTrackStore.tasks -> TodoItem.fromJson`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| ActivityEntry.fromJson | Parse a stored entry | Map<String, dynamic> |
| ActivityEntry.toJson | Serialize with `toIso8601String` | none |
| TodoItem.fromJson | Parse a stored task | Map<String, dynamic> |
| TodoItem.toJson | Serialize | none |
| ActivityRepository.log | Append an activity; optionally reschedule atomically | text, at?, reschedule |

## 5. Edge Cases
- Lists returned are unmodifiable snapshots; mutating them throws.
- Timestamps are local (no UTC conversion); day grouping uses the local date.
- Adding a repository member requires implementing it in FocusTrackStore and any test fakes.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | ActivityEntry, TodoItem, ActivityRepository |
