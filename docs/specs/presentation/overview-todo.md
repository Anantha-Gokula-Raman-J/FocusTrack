# Overview and to-do panel spec
Source: lib/presentation/overview_view.dart, lib/presentation/todo_panel.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Dashboard page 0: header with "Review your day", stat cards (countdown, counts), manual log composer, newest-first activity journal for `selected`, and the to-do panel. Contracts: prompts.md, ui.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| OverviewView.dashboard | overview_view.dart:15 | Page layout; 'Review your day' sets page 1 + today (:34-37) |
| OverviewView.stat | overview_view.dart:97 | Stat card |
| OverviewView.composer | overview_view.dart:142 | Manual log; button -> logNote() (:175) |
| OverviewView.activityList | overview_view.dart:185 | Selected day entries reversed (newest first) |
| TodoPanel.todoPanel | todo_panel.dart:13 | Add (:27 submit, :33 button), checkbox setTaskDone (:59) |
| TodoPanel.deleteTask | todo_panel.dart:106-125 | Confirmation dialog then removeTask (:124) |

## 3. Data Flows
- Manual log: `OverviewView.composer -> WorkspaceController.logNote -> ActivityRepository.log(reschedule: false)`
- Add task: `TodoPanel.todoPanel -> WorkspaceController.addTask`
- Complete: `TodoPanel.todoPanel checkbox -> WorkspaceController.setTaskDone`
- Delete: `TodoPanel.deleteTask -> showDialog -> WorkspaceController.removeTask`
- Journal: `OverviewView.activityList -> ActivityRepository.activitiesForDay(selected).reversed`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| OverviewView.dashboard | Page body | context |
| OverviewView.composer | Uses `model.note` | context |
| OverviewView.activityList | Read-only list | context |
| TodoPanel.todoPanel | Uses `model.task` | context |
| TodoPanel.deleteTask | Asks before deleting | context, index |

## 5. Edge Cases
- Buttons are disabled while `model.busy`.
- Checked tasks render struck through (test 'Dashboard logs work, persists checked tasks…').
- Manual log does not reset the reminder.
- Narrow (<960) layout wraps controls without clipping (layout_test.dart).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | dashboard, stat, composer, activityList, todoPanel, deleteTask |
