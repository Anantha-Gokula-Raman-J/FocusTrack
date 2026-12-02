# Day statistics spec
Source: lib/domain/day_stats.dart | Language: Dart (pure, no Flutter) | Commit: a44b550 (+ working tree) | Generated: 2026-12-02

## 1. Overview
Pure day arithmetic and summaries behind the "rich" dashboard widgets (ui.md, owner request 2026-12-02): week strip, glance rings, seven-day notes chart, month heatmap, timeline gaps and relative times, Days summary cards and preset cards. Inputs are day keys (`yyyy-MM-dd`, local), `ActivityEntry` and `TodoItem` values; nothing here reads storage. The controller wraps these as getters (application/navigation-reports.md); views never compute them in `build`.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| TaskProgress (done, total, left, fraction, percent) | day_stats.dart:9-26 | Done/total of a list; fraction 0 for an empty list |
| TaskProgress.of | day_stats.dart:11 | Count a day's tasks |
| shiftDay | day_stats.dart:31 | Calendar-day shift via `DateTime(y, m, d + n)` (DST-safe) |
| weekOf | day_stats.dart:37 | Monday..Sunday containing a day (week strip) |
| daysEnding | day_stats.dart:43 | N days ending with a day, oldest first (7-day chart) |
| monthGrid | day_stats.dart:49 | Monday-first month cells: leading/trailing `null`s to whole weeks (heatmap) |
| heatLevel | day_stats.dart:64 | Notes -> tint level 0 (none), 1 (1), 2 (2-3), 3 (4-6), 4 (7+) |
| checkInFraction | day_stats.dart:76 | Elapsed share of the interval, clamped 0..1 (1 when due or interval ≤ 0) |
| noteSpan | day_stats.dart:88 | First and last note time, null without notes |
| gapsBefore | day_stats.dart:100 | Per entry: quiet time since the previous note when strictly longer than 2 h |
| durationLabel | day_stats.dart:114 | "2 h 15 min" / "2 h" / "45 min" (negative -> "0 min") |
| timelineNow | day_stats.dart:124 | Time of the timeline "now" marker: the later of now and the newest note (clock moved back, imported data) |
| relativeLabel | day_stats.dart:133 | "just now" (also for future times), "25 min ago", "2 h ago" (whole hours) |
| checkInsPerDay | day_stats.dart:141 | Check-ins in an 8-hour day: `480 ~/ minutes` (0 for ≤ 0) |
| attentionDaysOf | day_stats.dart:147 | Days with unfinished tasks plus every `carriedFrom` origin (heatmap marigold dot) |

## 3. Data Flows
- Glance tasks ring / list bar / week badge / Days summary: `WorkspaceController.progressOn(day) -> ActivityRepository.tasksForDay -> TaskProgress.of`
- Check-in ring: `WorkspaceController.checkInProgress -> checkInFraction(now, store.nextPrompt, store.interval)`
- Week strip: `WorkspaceController.thisWeek -> weekOf(today)`; notes per tile `notesOn(day)`
- Notes mini chart: `WorkspaceController.lastSevenDays -> daysEnding(today, 7)`
- Heatmap: `MonthHeatmap -> monthGrid(shownMonth) + heatLevel(notesOn(day)) + WorkspaceController.attentionDays -> attentionDaysOf({day: tasksForDay(day)})`
- Timeline: `DayTimeline -> gapsBefore(entries)`, `timelineNow(entries, now)` -> marker, `relativeLabel(entry.at, marker)` (today only)
- Days summary: `DaySummary -> noteSpan(activitiesForDay(day))`, `durationLabel`
- Preset cards: `PreferencesView.presetCard -> checkInsPerDay(minutes)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| weekOf / daysEnding / shiftDay | Day lists for strips and charts | day key, count / shift |
| monthGrid | Heatmap cells | year, month |
| checkInFraction | Ring fill | now, next, interval |
| gapsBefore | Timeline gap markers | entries (stored order), threshold = 2 h |
| attentionDaysOf | Heatmap dots | map day -> tasks |

## 5. Edge Cases
- Exactly 2 h between notes is not a gap (strictly greater).
- A note timed after now moves the marker to that note's time, so the marker never shows an earlier time than a note above it (edge-cases.md).
- A deadline further away than one interval (e.g. right after start of day) gives fraction 0; overdue gives 1.
- Day arithmetic never adds `Duration(days: n)`, so 23/25-hour DST days cannot skip or repeat a day.
- Months that start on Sunday need six weeks (42 cells).
- Finished tasks without `carriedFrom` never mark a day; a finished carried task still marks its origin day (it was carried forward).
- Tests: test/day_stats_test.dart (all functions); controller wrappers in workspace_controller_test.dart 'Dashboard getters and Days navigation commands'.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-02 | uncommitted | New: pure computations for the rich dashboard widgets | all |
| 2026-12-02 | uncommitted | Round 4 (E2E and coverage): timelineNow (fix: a note after now sat above an earlier "now" marker) | timelineNow |
