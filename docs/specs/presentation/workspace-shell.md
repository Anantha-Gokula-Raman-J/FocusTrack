# Workspace shell spec
Source: lib/presentation/workspace_shell.dart | Language: Dart | Commit: 2cc34a8 (+ working tree) | Generated: 2026-12-01

## 1. Overview
`Home` (StatefulWidget, :14; optional `themeMode` ValueNotifier<ThemeMode>, :19) / `_HomeState` (:24) creates exactly one `WorkspaceController`, rebuilds on its notifications, and picks the popup or a dashboard page. Narrow mode is LayoutBuilder width < 960 (ui.md). The surface-coloured navigation rail (220px, 80px icon-only when narrow) shows the app mark (28px ink square with a marigold dot) and "FocusTrack", the pages "Today", "Days", "Preferences" (selected = tonal ink pill, bold label and a 3px marigold indicator on the left edge), and a footer with a small check-in ring (CheckInRing, tap = Log now), the countdown and a "Log now" button (narrow: the ring alone). Pages cross-fade (with a slight rise) through an AnimatedSwitcher; each page has its own scroll view keyed by page, so a page always opens at the top.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| _HomeState.initState | workspace_shell.dart:30-60 | Build controller (passes `themeMode: widget.themeMode`) with snackbar `onMessage` and `beforePrompt` (clear snackbars); `initialize()` |
| _HomeState.refresh | workspace_shell.dart:62-64 | setState when mounted |
| _HomeState.dispose | workspace_shell.dart:67-71 | Remove listener, dispose controller |
| _HomeState.pages | workspace_shell.dart:74 | Labels/icons; index 0 Overview ("Today"), 1 Reports ("Days"), 2 Preferences |
| _HomeState.build | workspace_shell.dart:81 | Popup switch; rail + AnimatedSwitcher(SingleChildScrollView keyed by `model.page`, primary: false; page max width 1200) |
| sidebar | workspace_shell.dart:143 | Rail layout |
| appMark | workspace_shell.dart:181 | App mark (semantics label FocusTrack) |
| navItem | workspace_shell.dart:202 | Tooltip = label; Semantics(selected); onTap sets page and clears error; animated pill and indicator |
| checkIn | workspace_shell.dart:295 | CheckInRing(size 56) + "Next check-in" + countdown + "Log now" -> showPrompt (disabled while busy); narrow: ring only (tooltip 'Log now') |

## 3. Data Flows
- Start: `FocusTrackApp.build -> Home(store, themeMode: notifier) -> _HomeState.initState -> WorkspaceController(store, themeMode: ..., ...) -> addListener(refresh) -> WorkspaceController.initialize`
- Rebuild: `WorkspaceController.update -> notifyListeners -> refresh -> build`
- Navigate: `navItem onTap -> WorkspaceController.update(page, error = null)`
- Log now: `checkIn (button or ring) -> WorkspaceController.showPrompt`
- Page switch: `model.page -> AnimatedSwitcher (motion() duration, zero under disableAnimations) -> new keyed scroll view at offset 0`
- Popup: `build -> model.prompt ? (model.reviewingTasks ? TaskReview : ActivityPrompt)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| _HomeState.initState | Controller lifecycle start | widget.store, widget.themeMode (nullable) |
| _HomeState.build | Top-level layout | context |
| sidebar | Navigation rail | context, narrow: bool |
| navItem / checkIn | Rail item / rail footer | index, icon, label, narrow / narrow |
| _HomeState.dispose | Teardown | none |

## 5. Edge Cases
- `onMessage` ignores calls after unmount.
- A new message replaces any shown or queued snackbar (`clearSnackBars` + `removeCurrentSnackBar` first, like `beforePrompt`; instant, so no exit animation outlives the shell), so quick repeated actions (e.g. preset clicks) never leave a backlog of stale confirmations. Found by the end-to-end Preferences journey (2026-12-02).
- The snackbar is floating with `margin.left = rail width (80 narrow / 220 wide) + 24`, so it covers only the page column and never the rail "Log now" button / check-in ring. Found live on the Release build (2026-12-02: a full-width snackbar swallowed a click on Log now for ~4 s); test interaction_test.dart "Confirmation snackbar never covers Log now at <size>" (1280x900 and 760x600).
- The same snackbar announces Preferences save errors (`saveSetting` failure: startup, theme, interval), so the error is shown once and inside the viewport (test interaction_test.dart "A failed theme save is announced inside the 760x600 viewport").
- `beforePrompt` clears snackbars so they do not appear inside the small popup.
- One controller/timer per shell; disposing the shell cancels the timer and native handler.
- Nav items keep tooltips in both modes; tests find pages by tooltip ('Today', 'Days', 'Preferences').
- Rail fits 760x600 at 125% text (layout_test.dart).
- During the 220ms cross-fade both pages are in the tree; neither scroll view claims the primary scroll controller.
- Scroll position is not kept per page (each switch starts at the top); before this change the shared scroll view kept the previous page's offset.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | initState, refresh, dispose, build, sidebar |
| 2026-12-01 | working tree | "Day planner" redesign: breadcrumb bar and slogan card removed; nav labels Today/Days/Preferences; rail footer with next check-in and Log now | build, sidebar, navItem, checkIn, pages |
| 2026-12-02 | uncommitted | Rich pass: app mark, tonal pill + marigold indicator, footer check-in ring, AnimatedSwitcher page change with per-page scroll views | build, sidebar, appMark, navItem, checkIn |
| 2026-12-02 | uncommitted | Round 4 (E2E and coverage): onMessage clears shown/queued snackbars before showing the new one (stale backlog after quick preset clicks) | _HomeState.initState |
| 2026-12-02 | uncommitted | Live-test fix: `onMessage` snackbar margin left = rail width + 24 so it never covers the rail Log now button | _HomeState.initState |
| 2026-12-02 | uncommitted | Theme choice: `Home.themeMode` (optional ValueNotifier<ThemeMode>) passed to the controller; `_HomeState.p` palette getter; the `onMessage` snackbar now also carries Preferences save errors (startup, theme, interval) via `WorkspaceController.saveSetting`; line refs refreshed | Home, initState, p |
