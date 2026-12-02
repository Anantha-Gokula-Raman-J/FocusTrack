# application module spine
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
`WorkspaceController` (ChangeNotifier, workspace_controller.dart:13) owns all transient UI state and every user workflow: reminder timer, popup transitions, logging, tasks, interval/startup preferences, clipboard, selected day/page/filter. It reaches storage only through `ActivityRepository` and Windows only through `WindowsDesktop`. It never holds a BuildContext (guarded by scripts/check-architecture.ps1).

## Shared state (fields, lines 18-47)
`store` (ActivityRepository), `desktop` (WindowsDesktop, const default), `onMessage`/`beforePrompt` callbacks from the shell; text controllers `note`, `promptNote`, `task`, `customInterval`; `timer`; flags `prompt`, `busy`, `startup`, `reviewingTasks`; `intervalError`, `error`; `selected` (day key), `page` (0 overview, 1 reports, 2 preferences), `filter`, `lastDay`.

## Shared helpers
- `update(change)` :23-27 — no-op after dispose, else mutate + notifyListeners.
- `save(operation)` :111-128 — the busy guard. Returns false at once if `busy`; sets busy, clears `error`, runs the operation; on exception sets `error = 'Could not save. Your input is still here. …'` and returns false; always clears busy.
- `message(text)` :107-109 — forwards to the shell snackbar when mounted.
- `countdown` :29-32 — 'Due now' or 'In N min' from `store.nextPrompt`.

## Submodules
- `prompt-workflow.md` — initialize/timer/desktop events, showPrompt, dismiss, logNote, dispose.
- `tasks.md` — addTask, setTaskDone, removeTask.
- `preferences.md` — initializeStartup, setStartup, applyCustomInterval, updateInterval.
- `navigation-reports.md` — copy, selected/page/filter mutations.

## Cross-module flows
- Every persisted command: `Widget callback -> WorkspaceController.<command> -> save -> ActivityRepository.<command> -> FocusTrackStore.change`.
- Native events: `FlutterWindow Emit -> WindowsDesktop.listen handler -> WorkspaceController.initialize listener -> showPrompt / dismiss / openDashboard / quit`.

## Calls into
domain (ActivityRepository, dayKey), platform (WindowsDesktop), Flutter services (Clipboard, WidgetsBinding.endOfFrame).
