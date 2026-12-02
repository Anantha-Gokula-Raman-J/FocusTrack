# domain module spine
Source: lib/domain/ | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
Pure values and contracts with no Flutter, `dart:io` or sibling-layer imports (enforced by scripts/check-architecture.ps1). Defines what the application layer may ask of storage and how reports are formatted.

## Shared types
- `ActivityEntry {at: DateTime, text: String}` — activity_entry.dart:1-10; `fromJson` :5, `toJson` :9.
- `TodoItem {text: String, done: bool}` — todo_item.dart:1-8; `fromJson` :5, `toJson` :7.
- `ActivityRepository` (abstract) — activity_repository.dart:5-25; implemented only by `FocusTrackStore` (data).
- `ReportFormatter` — report_formatter.dart:6-18.
- Date helpers `timeLabel` :1, `dateLabel` :6, `dayKey` :25 — date_labels.dart.
- Day statistics (pure): `TaskProgress`, `weekOf`, `daysEnding`, `monthGrid`, `heatLevel`, `checkInFraction`, `noteSpan`, `gapsBefore`, `durationLabel`, `relativeLabel`, `checkInsPerDay`, `attentionDaysOf` — day_stats.dart (see day-stats.md).

## Submodules
- `entities-contract.md` — entities and the repository contract.
- `report-formatter.md` — text / bullets / JSON exports and date labels.
- `day-stats.md` — pure day arithmetic and summaries for the dashboard widgets.

## Cross-module flows
- `WorkspaceController -> ActivityRepository.<command>` (dynamic dispatch -> FocusTrackStore).
- `FocusTrackStore.daily* -> ReportFormatter.*`.

## Calls into
Nothing outside `dart:convert`.

## History
| Date | Commit | Change |
| --- | --- | --- |
| 2026-12-02 | uncommitted | day_stats.dart (pure computations for the rich dashboard widgets) and day-stats.md added |
