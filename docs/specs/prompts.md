# Prompt and task specification
- Dashboard/tray -> activity: timer deadline, tray Log now, or Preview. Guard prompt/busy; clear snackbars; render popup before native prompt request after endOfFrame.
- Activity -> checklist: validate trimmed note; atomically persist note and next deadline; only after success clear input and review tasks.
- Activity -> tray: Skip/native close persists next deadline without activity; clear draft after successful scheduling.
- Checklist -> tray: Done/native close does not log again or reschedule.
- Popup -> dashboard: explicit open first dismisses popup; failed dismissal/busy blocks transition.
- Dashboard manual log saves without resetting reminder.
- Timer checks every 10 seconds; overdue deadline triggers once while prompt/busy prevent duplicates.
- Midnight advances selected day only if it was the previous current day.
- Start of day: the first time the app runs on a new local day (launch, sign-in startup, or the first timer tick after the date changes, e.g. resume from sleep) it opens the dashboard on Today instead of the activity popup, rolls unfinished tasks over, records dayStartedOn and schedules the next reminder one interval later. It never interrupts an open popup or a busy save; it retries on the next tick. The dashboard opens once per day even if the start-of-day write fails (the error is shown there, the write is retried on later ticks, and reminders keep running). The rail's "Log now" is another entry to the activity popup, like tray Log now.

Tasks belong to a day (storage.md taskDays). The dashboard and popup show and edit today's list only; carried tasks show their origin day. Reports show the selected day's tasks read-only. Tasks have text/done plus optional carriedFrom. Add trims text. Empty input is ignored by UI/rejected by repository. Completion persists immediately and strikes through text. Dashboard deletion requires confirmation; popup only completes tasks. Disable mutations during saves. Commands use list indices: concurrent reordering would require stable IDs and a migration plan.

Failure: rollback, retain note, display error, never enter checklist after failed log; busy clears. Disposal cancels timer and native listener.

Tests: interaction_test.dart covers dashboard and popup journeys; workspace_controller_test.dart forces write failure/retry; layout_test.dart checks narrow/increased-text popup; integration_test/app_e2e_test.dart (scripts/e2e.ps1) runs every journey end to end on the Windows embedder with a mocked native channel and asserts the JSON on disk. Native placement requires manual Windows testing.
