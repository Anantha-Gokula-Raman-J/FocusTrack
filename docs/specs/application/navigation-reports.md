# Navigation and reports state spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Plain state that views read and write: current page, selected day, search filter, and clipboard copy. Report strings come from `ActivityRepository.dailyText / dailyBullets / dailyJson` (see domain/report-formatter.md). Contract: reports.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| copy | workspace_controller.dart:203-206 | Write report text to the clipboard, then confirm |
| update | workspace_controller.dart:23-27 | Views set `page`, `selected`, `filter`, clear `error` |

## 3. Data Flows
- Copy day's work: `ReportsView button -> ActivityRepository.dailyText -> copy -> Clipboard.setData -> message('Copied to clipboard.')`
- Copy bullets: `ReportsView button -> ActivityRepository.dailyBullets -> copy`
- Copy JSON: `ReportsView button -> ActivityRepository.dailyJson -> copy`
- Change day: `datePicker / ReportsView day chip -> update(selected = dayKey)`
- Search: `ReportsView TextField.onChanged -> update(filter)` (display only)
- Navigate: `Home sidebar onTap / OverviewView 'Review your day' -> update(page, selected or error)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| copy | Success message only after the clipboard write completes | value: String |
| update | Generic mutate + notify | change: VoidCallback |

## 5. Edge Cases
- The filter never affects exports — copies read the whole selected day.
- A clipboard exception propagates (no try/catch in copy), so no false success message.
- Empty day -> text/bullet buttons disabled in the view; JSON stays copyable.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | copy, update |
