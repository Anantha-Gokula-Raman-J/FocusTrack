# Reports view ("Days") spec
Source: lib/presentation/reports_view.dart, lib/presentation/month_heatmap.dart, lib/presentation/day_summary.dart | Language: Dart | Commit: 2cc34a8 (+ working tree) | Generated: 2026-12-01

## 1. Overview
Page 1, labelled "Days" in navigation (class names unchanged). Wide (content ≥900px): a 392px left column with the month heatmap (Mon-first grid, cells tinted paper → ink by notes per day in five steps, marigold dot on days with unfinished or carried-forward tasks, selected day outlined in ink, today underlined, previous/next month buttons up to the current month, legend) and "Recent days" (10 newest + "Pick a date"); right: the selected day's long date, three summary cards (Notes, Time span "09:00–17:40" with duration, Tasks "N of M" done), the three copy actions, search, the day's timeline (DayTimeline with gap markers, no now marker), the day's tasks read-only and the raw JSON expander. Narrow (<900): heatmap beside "Recent days" (stacked under 640), then the detail. The day chips of the previous design are gone (the heatmap replaces them). Contracts: reports.md, prompts.md (reports show the selected day's tasks read-only), ui.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| ReportsView.recentDays | reports_view.dart:21 | activityDays ∪ taskDays ∪ {today, selected}, newest first, 10 max |
| ReportsView.reports | reports_view.dart:30 | Wide/narrow layout |
| ReportsView.recentPanel | reports_view.dart:78 | "Recent days" + datePicker (wraps), list of dayTile |
| ReportsView.dayTile | reports_view.dart:112 | tap -> `model.selectDay(day)` (:119) |
| ReportsView.dayDetail | reports_view.dart:144 | Header, DaySummary, copy actions, search, timeline panel, tasks panel, raw JSON |
| Copy with times / as bullets / JSON | dayDetail | copy(dailyText / dailyBullets / dailyJson); text and bullets disabled when the day is empty |
| Search | dayDetail | update(filter = value) |
| ReportsView.taskLine | reports_view.dart:271 | Read-only task line (check icon, struck text when done, carried chip) |
| MonthHeatmap.build | month_heatmap.dart:29 | Header (tooltips 'Previous month' / 'Next month' -> shiftMonth(∓1); next disabled at the current month, previous at Jan 2000), weekday letters, `monthGrid(shownMonth)`, legend |
| MonthHeatmap.dayCell | month_heatmap.dart:140 | Key `heat-<day>`; fill `levels[heatLevel(notesOn(day))]` (ink text on levels 0–2, surface on 3–4); attention dot; selected outline; today underline; whole cell (44–52px) is the InkWell -> selectDay(day); future days inert and faint; semantics label with date, notes, tasks |
| MonthHeatmap.legend | month_heatmap.dart:234 | "Fewer notes ▢▢▢▢▢ More", "● Open or carried tasks" |
| DaySummary.build / stat | day_summary.dart:18 | `activitiesForDay`, `noteSpan`, `durationLabel`, `progressOn(day)`; always one IntrinsicHeight Row of three cards (the layout breakpoints keep the summary at least 484px wide at every width the window allows, so the stacked <480 branch was removed as unreachable) |

## 3. Data Flows
- Copy: `ReportsView.dayDetail -> ActivityRepository.daily{Text,Bullets,Json}(selected) -> WorkspaceController.copy`
- Filter: `ReportsView.dayDetail -> ActivityRepository.activitiesForDay(selected) -> where(text contains filter, case-insensitive) -> DayTimeline`
- Tasks: `ReportsView.dayDetail -> ActivityRepository.tasksForDay(selected) -> taskLine` (no commands)
- Select day: `dayTile / MonthHeatmap.dayCell / datePicker -> WorkspaceController.selectDay(day)` (heatmap returns to that day's month)
- Month paging: `MonthHeatmap previous/next -> WorkspaceController.shiftMonth(±1) -> shownMonth`
- Heatmap data: `MonthHeatmap -> monthGrid / heatLevel (domain) + WorkspaceController.notesOn / attentionDays`
- Summary: `DaySummary -> activitiesForDay(selected) -> noteSpan / durationLabel; progressOn(selected)`
- Arrive from Today: `WeekStrip tile -> WorkspaceController.openDay(day)` (page 1, selected)

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| ReportsView.reports | Page body | context |
| MonthHeatmap | Calendar heatmap | model |
| DaySummary | Summary cards | model, day |

## 5. Edge Cases
- Heatmap cells are at least 44px (cell size clamps to 44–52; the wide column is sized for 48); heatmap tap, month paging and the next-month limit are covered by test 'Rich dashboard widgets navigate, prompt and prefill'.
- Days after today are not selectable (also refused by the date picker's lastDate); paging never passes the current month.
- The heatmap shows `selected`'s month until the user pages; opening a day (week strip) or selecting one resets it.
- Marigold dot = the day still has unfinished tasks (normally only today) or tasks were carried forward from it (`carriedFrom` origins).
- Search filters display only; copies always use the full day. Timeline heading shows "(N of M notes)" while filtering; no match -> "No notes match “…”".
- Empty day: text/bullet buttons disabled, JSON shows an empty array, summary shows "–" / "Nothing logged" / "No tasks".
- Past days hold only finished tasks (unfinished ones were carried to today by design); "No tasks on this day." when none.
- Export strings are produced by ReportFormatter and are unchanged.
- Renders: reports, reports-previous-month (1280x900), reports-narrow and reports-empty-narrow (760x600 @125%).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | reports |
| 2026-12-01 | working tree | "Days" redesign: day list column, copy labels ("Copy with times", "Copy as bullets", "Copy JSON"), shared DayTimeline, read-only tasks for the selected day, folder button removed | recentDays, reports, dayTile, dayChip, dayDetail, taskLine |
| 2026-12-02 | uncommitted | Review round 2: day chip hit targets padded on Windows via the theme (no code change here) | dayChip |
| 2026-12-02 | uncommitted | Rich pass: MonthHeatmap (new file) above Recent days (10), DaySummary cards (new file), day chips removed, selection via selectDay; wide breakpoint 900, narrow heatmap beside recent days | reports, recentPanel, dayTile, dayDetail, MonthHeatmap, DaySummary |
| 2026-12-02 | uncommitted | Theme choice palette swap: reports_view, month_heatmap (`p.heat` replaces `levels`, text on level 3+ uses `onInk`, `legend(p)`), day_summary and day_detail use `FocusPalette`; selected day text `onInk`; ProgressRing/ProgressBar colours nullable; no behaviour change in light | reports, MonthHeatmap, DaySummary, dayTile |
| 2026-12-02 | uncommitted | Search field bound to WorkspaceController.search, so the box keeps its text when Days is left and reopened (bug found while rendering the demo; test "Days search keeps its text and filter after leaving the page") | search field |
| 2026-12-04 | uncommitted | Coverage pass: `select` wrapper inlined into dayTile (`model.selectDay`); DaySummary stacked branch removed (unreachable: the layout breakpoints keep it ≥ 484px at every width the window allows); tests "Days: picking an earlier day in the list shows that day" and "Days and Preferences fit at …x600" (test/scenarios_test.dart) | dayTile, DaySummary.build |
| 2026-12-04 | uncommitted | Review fix round 1: line refs dayDetail :144, taskLine :271 (taskLine was already stale); width wording credits the layout breakpoints | dayDetail, taskLine, DaySummary.build |
