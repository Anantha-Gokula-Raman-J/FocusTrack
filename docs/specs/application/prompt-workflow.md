# Prompt workflow spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Reminder scheduling and the popup state machine: dashboard ⇄ activity prompt ⇄ checklist review ⇄ tray. Contracts: prompts.md, edge-cases.md. Depends on ActivityRepository (log, scheduleNext, nextPrompt) and WindowsDesktop (showPrompt, dismiss, openDashboard, quit).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| initialize | workspace_controller.dart:49-79 | Wire native events, start the 10 s timer, show recovery message |
| showPrompt | workspace_controller.dart:130-140 | Enter the activity popup (timer, tray Log now, Preview) |
| dismiss | workspace_controller.dart:142-152 | Skip/close the activity form, or Done/close the checklist |
| logNote | workspace_controller.dart:154-172 | Log from the dashboard composer or the popup |
| dispose | workspace_controller.dart:96-105 | Cancel timer, detach native handler, dispose inputs |

## 3. Data Flows
- Timer reminder: `Timer.periodic(10s) -> (midnight roll of selected) -> update -> showPrompt -> beforePrompt -> update(prompt=true) -> WidgetsBinding.endOfFrame -> WindowsDesktop.showPrompt`
- Tray Log now: `FlutterWindow Emit("logNow") -> WindowsDesktop.listen -> initialize listener -> showPrompt`
- Popup log: `ActivityPrompt Log button -> logNote(fromPrompt: true) -> save -> ActivityRepository.log(reschedule: true) -> update(reviewingTasks = true)`
- Popup skip: `ActivityPrompt Skip / native close Emit("skip") -> dismiss -> save(ActivityRepository.scheduleNext) -> promptNote.clear -> WindowsDesktop.dismiss -> update(prompt = false)`
- Checklist done: `TaskReview Done / Emit("skip") -> dismiss (reviewingTasks: no scheduleNext) -> WindowsDesktop.dismiss -> update(prompt = false)`
- Open from tray during popup: `Emit("open") -> initialize listener -> dismiss -> (abort if still prompt or busy) -> update(page = 0) -> endOfFrame -> WindowsDesktop.openDashboard`
- Quit: `Emit("quit") -> initialize listener -> (if !busy) WindowsDesktop.quit`
- Dashboard log: `OverviewView composer -> logNote() -> save -> ActivityRepository.log(reschedule: false) -> message('Activity saved to your day.')`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| initialize | Called once from _HomeState.initState | none |
| showPrompt | Guarded by `prompt || busy` | none |
| dismiss | Guarded by `busy`; schedules next only when not reviewing tasks | none |
| logNote | Validates trimmed text, saves, enters checklist when from popup | fromPrompt: bool |
| dispose | Teardown | none |

## 5. Edge Cases
- Empty/whitespace note -> `error = 'Add a few words about your current work.'`, nothing saved (:156-159).
- Save failure -> note retained, no checklist, error shown, busy cleared (save :120-127; logNote :164).
- Overdue deadline on restart -> first timer tick (≤10 s) prompts once; `prompt || busy` prevents duplicates (:70-71).
- Midnight -> `selected` advances only if it was the previous current day (:66-68).
- dismiss while reviewing the checklist -> no reschedule and no second log (:144).
- scheduleNext fails on skip -> popup stays open (:144 returns early).
- Open requested while busy or dismissal failed -> dashboard not opened (:56).
- Quit ignored while busy (:61).
- After dispose, update/message are no-ops (mounted guard).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | initialize, showPrompt, dismiss, logNote, dispose |
