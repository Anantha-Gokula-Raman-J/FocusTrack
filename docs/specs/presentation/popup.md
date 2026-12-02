# Popup (activity prompt and checklist) spec
Source: lib/presentation/activity_prompt.dart, lib/presentation/task_review.dart | Language: Dart | Commit: 2cc34a8 (+ working tree) | Generated: 2026-12-01

## 1. Overview
The compact 460x380 popup content, sharing `popupFrame` (1px rule frame on surface, pinned header and footer, scrolling content) and `popupHeader` (current time in Bahnschrift + label + close). ActivityPrompt: "Check-in" header, question "What are you working on?", multiline note field, then "Working on…" with today's open tasks as chips (tap = the note becomes the task text, editable before Log; carried tasks get a history icon), footer "Next: today's list (N left)" + Skip / Log. After a successful log TaskReview shows "Note saved", "Today's list" checkboxes with carried chips, footer "N of M done" over an animated progress bar + Done. Contracts: prompts.md, ui.md (scrolling content, usable footer, 125% text, legacy 440x330).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| ActivityPrompt.promptView | activity_prompt.dart:17 | Note field (`promptNote`, autofocus), close -> dismiss, task chips, Skip -> dismiss, Log -> logNote(fromPrompt: true) |
| ActivityPrompt.taskChips | activity_prompt.dart:78-127 | One horizontally scrollable row (key `task-chips`) of ActionChips per open task (keys `task-chip-<i>`, max `chipMaxWidth` 180px, ellipsis, tooltip 'Use as note: <full text>') -> prefillNote(text); disabled while busy |
| popupFrame | activity_prompt.dart:129 | Shared chrome; content Expanded, footer pinned |
| popupHeader | activity_prompt.dart:157 | Time + label + close button |
| TaskReview.taskReviewView | task_review.dart:18 | Close -> dismiss, CheckboxListTile list -> setTaskDone(day, index, todo, done) (day captured at render), footer TaskProgress "N of M done" + ProgressBar, Done -> dismiss |

## 3. Data Flows
- Chip: `ActivityPrompt.taskChips -> WorkspaceController.prefillNote(task.text) -> promptNote` (no write)
- Log: `ActivityPrompt.promptView -> WorkspaceController.logNote(fromPrompt: true) -> (success) reviewingTasks -> TaskReview`
- Skip: `ActivityPrompt.promptView -> WorkspaceController.dismiss -> ActivityRepository.scheduleNext -> WindowsDesktop.dismiss`
- Complete in popup: `TaskReview.taskReviewView (captures model.today) -> WorkspaceController.setTaskDone(day, index, todo, done)`
- Done: `TaskReview.taskReviewView -> WorkspaceController.dismiss (no reschedule)`
- List: `ActivityPrompt (count) / TaskReview -> WorkspaceController.todayTasks`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| ActivityPrompt.promptView | Activity form | context |
| ActivityPrompt.taskChips | Open-task shortcuts | open: List<TodoItem> |
| TaskReview.taskReviewView | Checklist | context |
| popupFrame / popupHeader | Shared popup layout (also drawn, scaled, by PopupPreview on Preferences) | header, content, footer / label, close |

## 5. Edge Cases
- No open tasks -> no "Working on…" row. Chips sit in one row that scrolls sideways; at 180px each 2–3 are visible at 460x380 and 125% (was one 380px chip per line, so only the first showed). The footer stays pinned (render activity-popup; test 'Rich dashboard widgets navigate, prompt and prefill' taps a chip at 460x380). journeys_test.dart 'Popup chips show 2-3 tasks in one row at 460x380 and 125%' asserts the row and scrolls to the last chip.
- Empty note -> validation error shown, no log (test 'Compact popup validates empty input and skips without logging').
- Buttons disabled while busy; Log/Done read "Saving…".
- Long checklist scrolls; footer stays usable at 460x380, 440x330 and 125% text (layout_test.dart renders activity-popup, checklist-popup).
- Only today's list is shown; finished tasks of earlier days never appear. Carried chip quiet once done.
- No delete in the popup.
- Checkbox on a list that changed since render (midnight) is refused; the error shows above the footer.
- A background rollover while the popup is open never sets busy or clears the popup's error.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | promptView, taskReviewView |
| 2026-12-01 | working tree | "Day planner" redesign: shared popupFrame/popupHeader, time header, new copy ("Check-in", "Note saved", "Today's list", "N left"), carried chip, note field autofocus | promptView, taskReviewView, popupFrame, popupHeader |
| 2026-12-02 | uncommitted | Review round 2: checklist passes the shown day and item; refusal shown via errorView | taskReviewView |
| 2026-12-02 | uncommitted | Rich pass: "Working on…" task chips prefill the note; checklist footer shows "N of M done" with a progress bar (was "N left") | promptView, taskChips, taskReviewView |
| 2026-12-02 | uncommitted | Round 4 (E2E and coverage): chip row: single horizontally scrollable row, 180px max per chip, full text in the tooltip; PopupPreview mirrors it | taskChips |
| 2026-12-02 | uncommitted | Theme choice palette swap: ActivityPrompt/TaskReview/PopupPreview use `FocusPalette` (popupFrame, popupHeader, taskChips wrapped in Builder; popupShadow; fake button text `onInk`); ProgressBar colours nullable; no behaviour change in light | popupFrame, popupHeader, taskChips, taskReviewView, PopupPreview |
