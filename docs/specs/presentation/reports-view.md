# Reports view spec
Source: lib/presentation/reports_view.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Page 1: date picker, copy buttons, data-folder button, recent-day chips, search field, filtered entry list, raw JSON expander. Contract: reports.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| ReportsView.reports | reports_view.dart:13 | Whole page; filtered `entries` (:14-17), sorted days (:18-19) |
| Copy day's work | reports_view.dart:43 | copy(dailyText); disabled when day empty |
| Copy as bullet points | reports_view.dart:51-52 | copy(dailyBullets); disabled when day empty |
| Copy JSON | reports_view.dart:59 | copy(dailyJson) |
| Open data folder | reports_view.dart:65 | desktop.openFolder(directoryPath) |
| Day chips | reports_view.dart:86 | update(selected = day) |
| Search | reports_view.dart:94 | update(filter = value) |
| Raw JSON | reports_view.dart:152 | SelectableText(dailyJson) |

## 3. Data Flows
- Copy: `ReportsView.reports -> ActivityRepository.daily{Text,Bullets,Json}(selected) -> WorkspaceController.copy`
- Filter: `ReportsView.reports -> ActivityRepository.activitiesForDay(selected) -> where(text contains filter, case-insensitive)`
- Folder: `ReportsView.reports -> WindowsDesktop.openFolder(ActivityRepository.directoryPath)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| ReportsView.reports | Page body | context |

## 5. Edge Cases
- Search filters display only; copies always use the full day.
- Empty day: text/bullet buttons disabled (checks unfiltered `activitiesForDay`), JSON shows an empty array.
- Days sorted newest first by string compare of `yyyy-MM-dd`.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | reports |
