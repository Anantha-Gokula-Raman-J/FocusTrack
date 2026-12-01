# presentation module spine
Source: lib/presentation/ | Language: Dart (Flutter widgets) | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
Stateless feature widgets that render `WorkspaceController` state and call its commands. Only the shell (`_HomeState`) is stateful: it owns the controller's lifecycle and snackbar callbacks. No raw JSON mutation, no MethodChannel strings (check-architecture.ps1). Contract: ui.md.

## Shared types and helpers
- Every feature widget takes `model: WorkspaceController` from the shell.
- components.dart: `title` :7, `panel` :55, `sectionTitle` :66, `errorView` :79 (shows `model.error`), `datePicker` :89 (sets `selected`, :98), `empty` :108.
- Theme colors/spacing: lib/app/app_theme.dart.

## Submodules
- `workspace-shell.md` — Home/_HomeState, page switch, sidebar, popup switch.
- `overview-todo.md` — OverviewView (dashboard, stats, composer, journal) + TodoPanel.
- `popup.md` — ActivityPrompt + TaskReview.
- `reports-view.md` — ReportsView.
- `preferences-view.md` — PreferencesView.

## Cross-module flows
- Render: `WorkspaceController.notifyListeners -> _HomeState.refresh -> setState -> build -> (prompt ? (reviewingTasks ? TaskReview : ActivityPrompt) : page view)`
- Command: `button callback -> WorkspaceController.<command>` (see application specs)

## Calls into
application (WorkspaceController), domain (dateLabel, timeLabel, dayKey, entities), platform only through `model.desktop.openFolder`.
