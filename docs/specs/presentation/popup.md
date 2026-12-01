# Popup (activity prompt and checklist) spec
Source: lib/presentation/activity_prompt.dart, lib/presentation/task_review.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
The compact 460x380 popup content. ActivityPrompt collects a note; after a successful log TaskReview lets the user check off tasks and press Done. Contracts: prompts.md, ui.md (scrolling content, usable footer, 125% text, legacy 440x330).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| ActivityPrompt.promptView | activity_prompt.dart:13 | Note field (`promptNote`), Skip (:35, :85 -> dismiss), Log (:92 -> logNote(fromPrompt: true)) |
| TaskReview.taskReviewView | task_review.dart:13 | Checkbox list (:70 -> setTaskDone), close/Done (:35, :96 -> dismiss) |

## 3. Data Flows
- Log: `ActivityPrompt.promptView -> WorkspaceController.logNote(fromPrompt: true) -> (success) reviewingTasks -> TaskReview`
- Skip: `ActivityPrompt.promptView -> WorkspaceController.dismiss -> ActivityRepository.scheduleNext -> WindowsDesktop.dismiss`
- Complete in popup: `TaskReview.taskReviewView -> WorkspaceController.setTaskDone`
- Done: `TaskReview.taskReviewView -> WorkspaceController.dismiss (no reschedule)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| ActivityPrompt.promptView | Activity form | context |
| TaskReview.taskReviewView | Checklist | context |

## 5. Edge Cases
- Empty note -> validation error shown, no log (test 'Compact popup validates empty input and skips without logging').
- Buttons disabled while busy.
- Long checklist scrolls; footer stays usable.
- No delete in the popup.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | promptView, taskReviewView |
