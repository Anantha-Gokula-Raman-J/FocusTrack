import 'activity_entry.dart';
import 'date_labels.dart';
import 'todo_item.dart';

/// Pure day arithmetic and summaries behind the dashboard widgets (week strip,
/// glance rings, month heatmap, timeline gaps). Day keys are `yyyy-MM-dd`.

/// Done/total for one day's list.
class TaskProgress {
  const TaskProgress(this.done, this.total);
  factory TaskProgress.of(Iterable<TodoItem> tasks) {
    var done = 0, total = 0;
    for (final task in tasks) {
      total++;
      if (task.done) done++;
    }
    return TaskProgress(done, total);
  }
  final int done;
  final int total;
  int get left => total - done;

  /// 0 when the list is empty.
  double get fraction => total == 0 ? 0 : done / total;
  int get percent => (fraction * 100).round();
}

DateTime _date(String day) => DateTime.parse(day);

/// [day] moved by [days] calendar days (calendar arithmetic, DST-safe).
String shiftDay(String day, int days) {
  final d = _date(day);
  return dayKey(DateTime(d.year, d.month, d.day + days));
}

/// Monday to Sunday of the week containing [day].
List<String> weekOf(String day) {
  final monday = shiftDay(day, -(_date(day).weekday - 1));
  return [for (var i = 0; i < 7; i++) shiftDay(monday, i)];
}

/// [count] consecutive days ending with [day], oldest first.
List<String> daysEnding(String day, int count) => [
  for (var i = count - 1; i >= 0; i--) shiftDay(day, -i),
];

/// Monday-first month grid: leading `null`s before the 1st, then every day of
/// the month, padded with `null`s to whole weeks.
List<String?> monthGrid(int year, int month) {
  final first = DateTime(year, month);
  final length = DateTime(year, month + 1, 0).day;
  final cells = <String?>[
    for (var i = 1; i < first.weekday; i++) null,
    for (var d = 1; d <= length; d++) dayKey(DateTime(year, month, d)),
  ];
  while (cells.length % 7 != 0) {
    cells.add(null);
  }
  return cells;
}

/// Heatmap tint level for a day's note count: 0 none, 1 one, 2 two or three,
/// 3 four to six, 4 seven or more.
int heatLevel(int notes) => notes <= 0
    ? 0
    : notes == 1
    ? 1
    : notes <= 3
    ? 2
    : notes <= 6
    ? 3
    : 4;

/// Share of the current interval already elapsed (0 just after a check-in,
/// 1 when it is due), clamped to 0..1.
double checkInFraction({
  required DateTime now,
  required DateTime next,
  required Duration interval,
}) {
  if (interval <= Duration.zero) return 1;
  final remaining = next.difference(now).inMilliseconds;
  final value = 1 - remaining / interval.inMilliseconds;
  return value.clamp(0.0, 1.0).toDouble();
}

/// First and last note time of a day, or null without notes.
({DateTime first, DateTime last})? noteSpan(List<ActivityEntry> entries) {
  if (entries.isEmpty) return null;
  var first = entries.first.at, last = entries.first.at;
  for (final entry in entries) {
    if (entry.at.isBefore(first)) first = entry.at;
    if (entry.at.isAfter(last)) last = entry.at;
  }
  return (first: first, last: last);
}

/// For each entry, the quiet time since the previous one when it is longer
/// than [threshold]; null otherwise (always null for the first entry).
List<Duration?> gapsBefore(
  List<ActivityEntry> entries, {
  Duration threshold = const Duration(hours: 2),
}) {
  Duration? gap(int i) {
    if (i == 0) return null;
    final quiet = entries[i].at.difference(entries[i - 1].at);
    return quiet > threshold ? quiet : null;
  }

  return [for (var i = 0; i < entries.length; i++) gap(i)];
}

/// "2 h 15 min", "2 h", "45 min" (whole minutes, never negative).
String durationLabel(Duration duration) {
  final minutes = duration.inMinutes < 0 ? 0 : duration.inMinutes;
  final h = minutes ~/ 60, m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

/// Time shown by the timeline's "now" marker: the later of [now] and the
/// newest note, so the marker never sits after a note timed after it (clock
/// moved back, imported data).
DateTime timelineNow(List<ActivityEntry> entries, DateTime now) {
  var latest = now;
  for (final entry in entries) {
    if (entry.at.isAfter(latest)) latest = entry.at;
  }
  return latest;
}

/// "just now", "25 min ago", "2 h ago" (whole hours from one hour on).
String relativeLabel(DateTime at, DateTime now) {
  final minutes = now.difference(at).inMinutes;
  if (minutes < 1) return 'just now';
  if (minutes < 60) return '$minutes min ago';
  return '${minutes ~/ 60} h ago';
}

/// How many check-ins an interval gives in a working day of [hours].
int checkInsPerDay(int intervalMinutes, {int hours = 8}) =>
    intervalMinutes <= 0 ? 0 : (hours * 60) ~/ intervalMinutes;

/// Days that need attention on the heatmap: days that still hold unfinished
/// tasks, and days whose unfinished tasks were carried forward (every
/// `carriedFrom` origin).
Set<String> attentionDaysOf(Map<String, List<TodoItem>> taskDays) => {
  for (final MapEntry(key: day, value: tasks) in taskDays.entries)
    for (final task in tasks) ...[
      if (!task.done) day,
      if (task.carriedFrom != null) task.carriedFrom!,
    ],
};
