# Report formatter spec
Source: lib/domain/report_formatter.dart, lib/domain/date_labels.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Pure functions producing the three clipboard exports and date/time labels. Contract: reports.md. Tests: test/report_formatter_test.dart.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| ReportFormatter.json | report_formatter.dart:8-12 | `{date, activities[]}` pretty-printed with 2 spaces |
| ReportFormatter.bullets | report_formatter.dart:13-15 | `• text` per entry, continuation lines indented 2 spaces |
| ReportFormatter.text | report_formatter.dart:16-17 | `day` header then `HH:mm  text` lines |
| timeLabel | date_labels.dart:1-4 | ISO -> `HH:mm` |
| dateLabel | date_labels.dart:6-23 | `yyyy-MM-dd` -> `1 Dec 2026` |
| dayKey | date_labels.dart:25-26 | DateTime -> `yyyy-MM-dd` |

## 3. Data Flows
- Text export: `FocusTrackStore.dailyText -> activitiesForDay -> ReportFormatter.text -> timeLabel`
- Bullet export: `FocusTrackStore.dailyBullets -> activitiesForDay -> ReportFormatter.bullets`
- JSON export: `FocusTrackStore.dailyJson -> activitiesForDay -> ReportFormatter.json -> ActivityEntry.toJson`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| ReportFormatter.json | Export object (no tasks/preferences) | day: String, entries: List<ActivityEntry> |
| ReportFormatter.bullets | No date, no timestamps | entries |
| ReportFormatter.text | Keeps stored order | day, entries |
| timeLabel | Zero-padded 24h | iso: String |
| dateLabel | Short English month names | key: String |
| dayKey | Local-date key | time: DateTime |

## 5. Edge Cases
- CRLF and LF both become `\n  ` in bullets (`RegExp(r'\r?\n')`); a multiline note stays one bullet.
- Text export does not indent multiline continuations (only bullets do).
- Empty entries -> bullets `''`, text is just the day header, JSON `activities: []` (buttons for text/bullets are disabled in the UI).
- Unicode text is preserved as-is.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | json, bullets, text, timeLabel, dateLabel, dayKey |
