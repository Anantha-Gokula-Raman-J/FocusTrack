# Workspace shell spec
Source: lib/presentation/workspace_shell.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
`Home` (StatefulWidget, :13) / `_HomeState` (:20) creates exactly one `WorkspaceController`, rebuilds on its notifications, and picks the popup or a dashboard page. Narrow mode is LayoutBuilder width < 960 (ui.md).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| _HomeState.initState | workspace_shell.dart:23-40 | Build controller with snackbar `onMessage` and `beforePrompt` (clear snackbars); `initialize()` |
| _HomeState.refresh | workspace_shell.dart:42-44 | setState when mounted |
| _HomeState.dispose | workspace_shell.dart:47-51 | Remove listener, dispose controller |
| _HomeState.build | workspace_shell.dart:53 onward | Popup switch (:54-57); pages by `model.page` (:115-117: 0 Overview, 1 Reports, else Preferences) |
| sidebar | workspace_shell.dart:134 | Navigation; onTap sets page and clears error (:194-197) |

## 3. Data Flows
- Start: `FocusTrackApp.build -> Home -> _HomeState.initState -> WorkspaceController(...) -> addListener(refresh) -> WorkspaceController.initialize`
- Rebuild: `WorkspaceController.update -> notifyListeners -> refresh -> build`
- Navigate: `sidebar onTap -> WorkspaceController.update(page, error = null)`
- Popup: `build -> model.prompt ? (model.reviewingTasks ? TaskReview : ActivityPrompt)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| _HomeState.initState | Controller lifecycle start | widget.store |
| _HomeState.build | Top-level layout | context |
| sidebar | Navigation rail/column | context, narrow: bool |
| _HomeState.dispose | Teardown | none |

## 5. Edge Cases
- `onMessage` ignores calls after unmount.
- `beforePrompt` clears snackbars so they do not appear inside the small popup.
- One controller/timer per shell; disposing the shell cancels the timer and native handler.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | initState, refresh, dispose, build, sidebar |
