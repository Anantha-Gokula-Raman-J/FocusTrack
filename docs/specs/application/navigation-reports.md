# Navigation and reports state spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Plain state that views read and write: current page, selected day, search filter, and clipboard copy. Report strings come from `ActivityRepository.dailyText / dailyBullets / dailyJson` (see domain/report-formatter.md). Contract: reports.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| copy | workspace_controller.dart:419-422 | Write report text to the clipboard, then confirm |
| update | workspace_controller.dart:40-44 | Views set `page`, `selected`, `filter`, clear `error` |
| Dashboard read model | workspace_controller.dart:42-69 | `nextCheckIn` (HH:mm), `checkInProgress` (checkInFraction), `progressOn(day)` / `todayProgress` (TaskProgress), `notesOn(day)`, `thisWeek` (weekOf), `lastSevenDays` (daysEnding 7), `attentionDays` (attentionDaysOf over all task days); pure logic in domain/day-stats.md |
| shownMonth / canShowNextMonth | workspace_controller.dart:73-82 | Heatmap month: follows `selected` until paged (`_month`); no paging past the current month |
| shiftMonth | workspace_controller.dart:99 | Page the heatmap by N months; ignored beyond the current month |
| selectDay | workspace_controller.dart:108 | Set `selected`, heatmap jumps back to its month (Days list, heatmap cell, date picker) |
| openDay | workspace_controller.dart:114 | Week strip: page = 1, selected = day, error cleared, month follows |

## 3. Data Flows
- Copy day's work: `ReportsView button -> ActivityRepository.dailyText -> copy -> Clipboard.setData -> message('Copied to clipboard.')`
- Copy bullets: `ReportsView button -> ActivityRepository.dailyBullets -> copy`
- Copy JSON: `ReportsView button -> ActivityRepository.dailyJson -> copy`
- Change day: `datePicker / ReportsView.dayTile / MonthHeatmap.dayCell -> selectDay(day)`
- Week strip: `WeekStrip.tile -> openDay(day)` (Days page on that day)
- Heatmap paging: `MonthHeatmap previous/next -> shiftMonth(±1) -> shownMonth`
- Search: `ReportsView TextField.onChanged -> update(filter)` (display only)
- Navigate: `Home navItem onTap -> update(page, error)`; Days page day list / heatmap / date picker -> `selectDay`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| copy | Success message only after the clipboard write completes | value: String |
| update | Generic mutate + notify | change: VoidCallback |
| selectDay / openDay | Pick a day (Days) / open Days on a day (Today) | day: String |
| shiftMonth | Heatmap month paging | months: int |

## 5. Edge Cases
- The filter never affects exports — copies read the whole selected day.
- A clipboard exception propagates (no try/catch in copy), so no false success message.
- Empty day -> text/bullet buttons disabled in the view; JSON stays copyable.
- `shownMonth` is not reset by midnight; selecting or opening a day resets it to that day's month.
- Getters read the repository on each build (notesOn calls activitiesForDay per day); fine for a month of data, no caching.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | copy, update |
| 2026-12-01 | working tree | Dashboard 'Review your day' button removed by the redesign; navigation flow updated (no controller change) | update |
| 2026-12-02 | uncommitted | Rich dashboard: read-model getters (progress, notes per day, week, last 7 days, attention days, check-in progress), heatmap month state, selectDay/openDay/shiftMonth | nextCheckIn, checkInProgress, progressOn, notesOn, thisWeek, lastSevenDays, attentionDays, shownMonth, shiftMonth, selectDay, openDay |
| 2026-12-02 | uncommitted | Line refs refreshed after the theme change shifted workspace_controller.dart | (refs only) |
