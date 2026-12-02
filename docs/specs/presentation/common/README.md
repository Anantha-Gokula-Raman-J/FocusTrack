# presentation module spine
Source: lib/presentation/ | Language: Dart (Flutter widgets) | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
Stateless feature widgets that render `WorkspaceController` state and call its commands. Only the shell (`_HomeState`) is stateful: it owns the controller's lifecycle and snackbar callbacks. No raw JSON mutation, no MethodChannel strings (check-architecture.ps1). Contract: ui.md.

## Shared types and helpers
- Every feature widget takes `model: WorkspaceController` from the shell.
- components.dart: `longDayLabel` :34 ("Tuesday 1 December"), `shortDayLabel` :40 ("Mon 30 Nov"), `carriedChip` :48 (marigold while open, quiet once done), `softShadow` + `panel` :62-79 (surface, 12px radius, rule border, one soft shadow level), `monthLabel` :82, `weekdayShort` :86, `heading` :90 (Bahnschrift heading + inline muted count), `errorView` :104, `datePicker` :111 ("Pick a date" -> `selectDay`), `emptyLine` :127, `emptyState` :133 (tonal icon badge + one line).
- motion.dart: `motion(context, ms)` :7 (every animation duration; zero under `MediaQuery.disableAnimations`), `PulseDot` :15 (marigold now dot, three breaths when shown or when its minute changes, then rests), `HoverHighlight` :104 (tonal row hover), `ProgressBar` :143 (animated thin bar).
- glance_widgets.dart: `ProgressRing` :12 (animated CustomPainter ring), `CheckInRing` :84 (next check-in ring, tap = showPrompt, tooltip 'Log now'), `MiniBars` :133 (7-day notes bars, today marigold), `GlanceRow` :192 (Today "at a glance" cards).
- week_strip.dart: `WeekStrip` (Today). month_heatmap.dart: `MonthHeatmap` (Days). day_summary.dart: `DaySummary` (Days). popup_preview.dart: `PopupPreview` (Preferences miniature).
- day_timeline.dart: `DayTimeline` (dashboard and Days page timeline).
- activity_prompt.dart: `popupFrame`, `popupHeader` (shared popup chrome, also used by TaskReview).
- Tokens and type roles: lib/app/app_theme.dart (`ink`, `paper`, `surface`, `rule`, `muted`, `marigold`, `errorRed`, `display()`, `body()`).

## Submodules
- `workspace-shell.md` — Home/_HomeState, page switch, sidebar, popup switch.
- `overview-todo.md` — OverviewView (Today: date, glance row, week strip, list, timeline, composer) + TodoPanel + DayTimeline + GlanceRow + WeekStrip.
- `popup.md` — ActivityPrompt (task chips) + TaskReview (progress footer).
- `reports-view.md` — ReportsView ("Days") + MonthHeatmap + DaySummary.
- `preferences-view.md` — PreferencesView (preset cards, cards with icons) + PopupPreview.

## Cross-module flows
- Render: `WorkspaceController.notifyListeners -> _HomeState.refresh -> setState -> build -> (prompt ? (reviewingTasks ? TaskReview : ActivityPrompt) : page view)`
- Command: `button callback -> WorkspaceController.<command>` (see application specs)

## Calls into
application (WorkspaceController), domain (dateLabel, timeLabel, dayKey, entities, day_stats via controller getters and a few pure helpers: gapsBefore, relativeLabel, durationLabel, noteSpan, heatLevel, monthGrid, checkInsPerDay, TaskProgress), platform only through `model.desktop.openFolder`.

## History
| Date | Commit | Change |
| --- | --- | --- |
| 2026-12-01 | working tree | "Day planner" redesign: components helpers replaced (title/sectionTitle/empty removed; date labels, carriedChip, heading, emptyLine added); new day_timeline.dart; popup chrome shared |
| 2026-12-02 | uncommitted | "Rich and modern" pass: motion.dart, glance_widgets.dart, week_strip.dart, month_heatmap.dart, day_summary.dart, popup_preview.dart; panel 12px + soft shadow; monthLabel, weekdayShort, emptyState; datePicker uses selectDay; all animations go through `motion()` |
