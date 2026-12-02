# Overview and to-do panel spec
Source: lib/presentation/overview_view.dart, lib/presentation/todo_panel.dart, lib/presentation/day_timeline.dart, lib/presentation/glance_widgets.dart, lib/presentation/week_strip.dart, lib/presentation/motion.dart | Language: Dart | Commit: 2cc34a8 (+ working tree) | Generated: 2026-12-01

## 1. Overview
Dashboard page 0 ("Today", "Day planner" tokens, "rich and modern" pass 2026-12-02): the long date (Bahnschrift 28); the "at a glance" row (tasks progress ring with "N of M done", next check-in ring with HH:mm and "in N min" — tap = Log now, notes today with a 7-day bar chart, today marigold); the week strip (Mon–Sun, notes bar and done-tasks badge per day, today outlined, today/earlier days open the Days page on that day); then today's list beside today's timeline (narrow <960: list, timeline, then the week strip under them so the list stays near the top). The list has a thin animated progress bar, carried tasks grouped first under "Carried over (n)" (then "Planned today"), hover highlight, done rows on a tonal fill, and the empty state "Plan your day: add the first task." The timeline shows notes oldest first as soft cards with a relative label ("2 h ago"), "2 h 15 min gap" markers for quiet stretches over 2 h, and ends in the pulsing marigold "now" dot, with the composer under it. The dashboard always shows today (`model.today`). Every number comes from the store via controller getters (domain/day-stats.md). Contracts: prompts.md, ui.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| OverviewView.dashboard | overview_view.dart:21 | Date, GlanceRow, WeekStrip (wide: above the columns; narrow: after the timeline), list/timeline Row (flex 5/6) or Column |
| OverviewView.timelinePanel | overview_view.dart:56 | "Timeline (N notes)", DayTimeline(activitiesForDay(today), now: DateTime.now()), composer |
| OverviewView.composer | overview_view.dart:81 | Note field (key `note-field`), errorView, Log -> logNote() |
| GlanceRow.build | glance_widgets.dart:197 | Three cards (keys `glance-tasks`, `glance-checkin`, `glance-notes`); ≥840 wide cards, 480–840 compact (ring above title + value), <480 one per line |
| ProgressRing | glance_widgets.dart:12 | Animated ring (TweenAnimationBuilder + CustomPainter), centre content scaled to fit |
| CheckInRing | glance_widgets.dart:84 | `checkInProgress` fill (marigold once due), centre `nextCheckIn` + countdown; InkWell -> showPrompt (disabled while busy); also the rail footer ring |
| MiniBars | glance_widgets.dart:133 | Notes per day for `lastSevenDays`, weekday initials, today marigold |
| WeekStrip.build / tile / badge | week_strip.dart:20 / :50 / :147 | `thisWeek` tiles (key `week-<day>`): weekday, date, notes bar (`notesOn`), badge from `progressOn(day)` ("✓ n", today "done/total"); tap -> `openDay(day)`; future days inert, no bar or badge |
| DayTimeline.build | day_timeline.dart:33 | Rows: gap markers (`gapsBefore`), note cards, optional now row with `PulseDot`; the now row shows `timelineNow(entries, now)` and relative labels are measured from it |
| DayTimeline.noteCard / gapMarker / row | day_timeline.dart:84 / :102 / :132 | Tonal card with `relativeLabel` (today only); "<durationLabel> gap"; time column + rule segment + dot |
| motion / PulseDot / HoverHighlight / ProgressBar | motion.dart:7 / :15 / :104 / :143 | `motion()` duration (zero under disableAnimations); now-dot breathing (3 pulses); row hover tint; animated progress bar (list, popup footer) |
| TodoPanel.todoPanel | todo_panel.dart:17 | Heading "(N left)"/"(all done)", ProgressBar, carried group then planned group (stored indices kept), emptyState, add field (key `task-field`, Enter submits) + Add (tooltip 'Add task') |
| TodoPanel.groupLabel | todo_panel.dart:101 | "Carried over (n)" / "Planned today" |
| TodoPanel.taskRow | todo_panel.dart:117 | HoverHighlight row; Checkbox -> setTaskDone(day, index, todo); AnimatedOpacity text (struck through when done); carried chip; Remove (tooltip 'Remove task') |
| TodoPanel.deleteTask | todo_panel.dart:175 | Confirmation dialog then removeTask(day, index, todo) |

## 3. Data Flows
- Manual log: `OverviewView.composer -> WorkspaceController.logNote -> ActivityRepository.log(reschedule: false)`
- Add task: `TodoPanel.todoPanel (Add or Enter) -> WorkspaceController.addTask`
- Complete: `TodoPanel.todoPanel (captures model.today) -> taskRow checkbox -> WorkspaceController.setTaskDone(day, index, todo, done)`
- Delete: `TodoPanel.taskRow -> deleteTask(day, index, todo) -> showDialog -> WorkspaceController.removeTask(day, index, todo)`
- Timeline: `OverviewView.timelinePanel -> ActivityRepository.activitiesForDay(model.today) -> DayTimeline -> gapsBefore / relativeLabel / timelineNow (domain)`
- List: `TodoPanel -> WorkspaceController.todayTasks -> TaskProgress.of`
- Glance: `GlanceRow -> WorkspaceController.todayProgress / checkInProgress / nextCheckIn / countdown / lastSevenDays / notesOn`
- Log now from the ring: `CheckInRing tap -> WorkspaceController.showPrompt`
- Week strip: `WeekStrip -> thisWeek / notesOn / progressOn`; tap `-> WorkspaceController.openDay(day)` (page 1, selected = day)

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| OverviewView.dashboard | Page body | context (narrow from shell) |
| GlanceRow | At-a-glance cards | model |
| CheckInRing | Ring that logs now | model, size (88 glance, 72 compact, 56 rail) |
| WeekStrip | Current week | model |
| DayTimeline | Shared timeline (also Days page) | entries, emptyText, now? |
| TodoPanel.todoPanel | Uses `model.task`, `model.todayTasks` | context |
| TodoPanel.deleteTask | Asks before deleting | context, day, index, todo |

## 5. Edge Cases
- Buttons, checkboxes, Remove and the check-in ring are disabled while `model.busy`.
- Checked tasks render struck through and muted (the Text keeps its lineThrough style; the fade is an AnimatedOpacity around it).
- Carried tasks are listed first but keep their stored index for commands; "Carried over (n)" counts open and done carried items (test 'Rich dashboard widgets navigate, prompt and prefill').
- Carried chip: marigold while open; quiet once done.
- List changed while a checkbox or the delete dialog was pending: refused, error shown; nothing written.
- Checkboxes keep a 48px hit target on Windows (theme `materialTapTargetSize: padded`); week tiles are ≥ 90px tall.
- Timeline: a note logged at a later clock time than now (clock change) reads "just now"; exactly 2 h between notes draws no gap marker.
- The now dot breathes three times when shown or when its minute changes, then rests (an endless pulse would keep `pumpAndSettle` and the GPU busy); nothing animates under `MediaQuery.disableAnimations` (test 'State animations stop when the platform disables animations').
- Narrow (<960) and 125% text: compact glance cards, list before timeline, week strip last, no clipping (layout_test.dart renders overview, overview-narrow, overview-empty, overview-empty-narrow).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | dashboard, stat, composer, activityList, todoPanel, deleteTask |
| 2026-12-01 | working tree | "Day planner" redesign: stat cards, header button and journal date picker removed; dashboard always shows today; DayTimeline (new file) oldest-first with now marker; list/timeline columns; carried chip; field keys | dashboard, timelinePanel, composer, DayTimeline, todoPanel, taskRow |
| 2026-12-02 | uncommitted | Review round 2: rows pass the shown day and item to setTaskDone/removeTask; delete dialog uses the captured item | taskRow, deleteTask |
| 2026-12-02 | uncommitted | Rich pass: GlanceRow (tasks ring, check-in ring = Log now, notes + 7-day bars), WeekStrip (openDay), list progress bar + carried group + hover + empty state, timeline note cards with relative time, gap markers, pulsing now dot | dashboard, GlanceRow, CheckInRing, MiniBars, WeekStrip, todoPanel, groupLabel, taskRow, DayTimeline |
| 2026-12-02 | uncommitted | Round 4 (E2E and coverage): now marker clamped to the newest note (a note after now no longer sits above an earlier marker) | DayTimeline.build, noteCard |
| 2026-12-02 | uncommitted | Spec sync: motion.dart (motion, PulseDot, HoverHighlight, ProgressBar) added to Source and APIs | motion helpers |
| 2026-12-02 | uncommitted | Theme choice palette swap: every hard-coded colour token replaced by `FocusPalette` (context.palette) in overview_view, todo_panel, day_timeline, day_summary, glance_widgets, week_strip, motion; `ProgressRing.color/track` and `ProgressBar.color/track` are now nullable and default from the palette; text on ink fills uses `onInk`; no behaviour change, light values identical | dashboard, todoPanel, DayTimeline, GlanceRow, WeekStrip, ProgressRing, ProgressBar |
