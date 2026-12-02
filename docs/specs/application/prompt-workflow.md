# Prompt workflow spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 (+ start of day, uncommitted) | Generated: 2026-12-01

## 1. Overview
Reminder scheduling, start of day and the popup state machine: dashboard ⇄ activity prompt ⇄ checklist review ⇄ tray. Contracts: prompts.md, edge-cases.md. Depends on ActivityRepository (log, scheduleNext, nextPrompt, dayStartedOn, needsRollover, rollover, startDay) and WindowsDesktop (showPrompt, dismiss, openDashboard, quit).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| initialize | workspace_controller.dart:150-175 | Wire native events, start the 10 s timer, schedule start of day after the first frame, show recovery message |
| tick | workspace_controller.dart:179-195 | Timer step: midnight roll of `selected`, startDayIfNeeded, then the overdue reminder once the day is started or its dashboard was opened (never on the tick that opened it) |
| startDayIfNeeded | workspace_controller.dart:208-222 | Once per local day: startDay write (retried each tick until it succeeds), page 0, open the dashboard once per process-day even if the write failed |
| _rolloverInBackground | workspace_controller.dart:227-238 | Housekeeping rollover outside `save`: no busy, no error change, failure retried next tick |
| showPrompt | workspace_controller.dart:293-303 | Enter the activity popup (timer, tray Log now, Preview) |
| _nextFrame | workspace_controller.dart:147-148 | endOfFrame bounded to 300 ms: Flutter pauses frames while the window is minimized (Win+M), and the native call after it is what restores the window |
| dismiss | workspace_controller.dart:305-315 | Skip/close the activity form, or Done/close the checklist |
| logNote | workspace_controller.dart:317-335 | Log from the dashboard composer or the popup |
| dispose | workspace_controller.dart:255-264 |
| prefillNote | workspace_controller.dart:122-127 | Popup task chip: replace the popup note with the task text, caret at the end (no write) | Cancel timer, detach native handler, dispose inputs |

## 3. Data Flows
- Launch / sign-in: `initialize -> addPostFrameCallback + ensureVisualUpdate -> startDayIfNeeded -> save(ActivityRepository.startDay(now)) (success or failure) -> _dayOpened = today -> update(page = 0) -> _nextFrame (endOfFrame, at most 300 ms) -> WindowsDesktop.openDashboard`
- Timer: `Timer.periodic(10s) -> tick -> (midnight roll of selected) -> update -> startDayIfNeeded -> (return if it just opened the dashboard, or if dayStartedOn != today && _dayOpened != today) -> showPrompt if overdue -> beforePrompt -> update(prompt=true) -> _nextFrame -> WindowsDesktop.showPrompt`
- Failing start of day: `startDayIfNeeded -> save(startDay) fails (error shown on the dashboard composer) -> dashboard opened once (_dayOpened) -> later ticks: save(startDay) retried, no reopen; overdue reminders run on the persisted deadline -> on success dayStartedOn = today, nextPrompt = now + interval`
- Postponed start of day: `startDayIfNeeded (prompt open) -> needsRollover ? _rolloverInBackground(store.rollover) : nothing -> retry on the next tick`; busy -> return immediately.
- Started day with pending rollover (e.g. legacy todos written by an older build): `startDayIfNeeded -> needsRollover -> _rolloverInBackground`; no dashboard.
- Tray Log now: `FlutterWindow Emit("logNow") -> WindowsDesktop.listen -> initialize listener -> showPrompt`
- Popup task chip: `ActivityPrompt.taskChips -> prefillNote(task.text) -> promptNote.value` (the user can edit before Log)
- Glance / rail check-in ring: `CheckInRing onTap -> showPrompt` (same as Log now)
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
| tick | Body of the 10 s timer; public for tests | none |
| startDayIfNeeded | Guarded by `busy`; popup open -> background rollover only; opens the dashboard at most once per day per process | none |
| showPrompt | Guarded by `prompt || busy` | none |
| dismiss | Guarded by `busy`; schedules next only when not reviewing tasks | none |
| logNote | Validates trimmed text, saves, enters checklist when from popup | fromPrompt: bool |
| dispose | Teardown | none |

## 5. Edge Cases
- Empty/whitespace note -> `error = 'Add a few words about your current work.'`, nothing saved.
- Save failure -> note retained, no checklist, error shown, busy cleared.
- Overdue deadline on restart, same day -> first timer tick (≤10 s) prompts once; `prompt || busy` prevents duplicates.
- Overdue deadline on a new day -> no popup; the dashboard opens and the next reminder is now + interval.
- startDay write failure -> error shown via save; the dashboard still opens once that day (in-memory `_dayOpened`, so a restart opens it again); reminders continue on the persisted deadline (not on the tick that opened the dashboard); startDay is retried every tick without reopening. When it finally succeeds it schedules the next reminder one interval later.
- Start of day happens once per day; a date change while the dashboard is visible re-opens/foregrounds it on Today.
- Midnight -> `selected` advances only if it was the previous current day; start of day does not touch `selected` (the dashboard always shows today), so a reviewed earlier day stays selected on Days.
- Silent rollover (popup open, or day already started) runs outside `save`: it never sets `busy` or clears `error`, so a failed popup Log keeps its message and a Log click is not swallowed; the store queue runs that Log after the rollover. A failed rollover is swallowed and retried next tick (data stays on disk).
- dismiss while reviewing the checklist -> no reschedule and no second log.
- scheduleNext fails on skip -> popup stays open.
- Open requested while busy or dismissal failed -> dashboard not opened.
- Quit ignored while busy.
- After dispose, update/message are no-ops (mounted guard).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | initialize, showPrompt, dismiss, logNote, dispose |
| 2026-12-01 | uncommitted | Start of day: tick extracted, startDayIfNeeded opens the dashboard once per day instead of the popup; silent rollover | initialize, tick, startDayIfNeeded |
| 2026-12-02 | uncommitted | Review round 2: dashboard opens once per day even when startDay fails (in-memory `_dayOpened`), reminders continue and startDay retries; no popup on the opening tick; start of day no longer sets `selected`; silent rollover runs outside `save` | tick, startDayIfNeeded, _rolloverInBackground |
| 2026-12-02 | uncommitted | Rich UI: prefillNote for popup task chips; check-in rings call showPrompt; line refs refreshed after the dashboard getters were added | prefillNote, showPrompt |
| 2026-12-02 | uncommitted | Frame waits before native window calls go through _nextFrame (bounded 300 ms): found live, a dashboard minimized via Win+M never reopened from the tray and a due popup would never show, blocking later reminders. Regression test "popup and tray open still reach Windows when frames pause" | _nextFrame, initialize, startDayIfNeeded, showPrompt |
| 2026-12-02 | uncommitted | Line refs refreshed after the theme change shifted workspace_controller.dart | (refs only) |
