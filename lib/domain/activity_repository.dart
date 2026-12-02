import 'activity_entry.dart';
import 'theme_choice.dart';
import 'todo_item.dart';

export 'theme_choice.dart';

/// A task command was aimed at a list that changed after it was shown
/// (for example a midnight rollover); nothing was written.
class TaskListChanged implements Exception {
  const TaskListChanged();
  static const message =
      'Today’s list changed before this could be applied. Nothing was '
      'changed; check the list and try again.';
  @override
  String toString() => message;
}

/// Application-facing contract. Mutable JSON stays inside the data adapter.
abstract class ActivityRepository {
  List<ActivityEntry> activitiesForDay(String day);

  /// Unmodifiable snapshot of one day's task list (empty when none).
  List<TodoItem> tasksForDay(String day);

  /// Day keys that currently hold tasks.
  Iterable<String> get taskDays;
  Iterable<String> get activityDays;
  DateTime get nextPrompt;
  int get intervalMinutes;
  Duration get interval;
  bool get startupInitialized;

  /// Day key of the last day whose start-of-day dashboard was opened.
  String? get dayStartedOn;

  /// Appearance choice; absent or invalid stored values read as system.
  ThemeChoice get themeMode;
  String? get recoveryMessage;
  String get path;
  String get directoryPath;
  Future<void> markStartupInitialized();
  Future<void> log(String text, {DateTime? at, bool reschedule = false});

  /// Task commands edit today's list (`dayKey(now ?? DateTime.now())`).
  /// With [expectedText], the write is refused with [TaskListChanged] when
  /// the item at [index] is missing or has different text.
  Future<void> addTask(String text, {DateTime? now});
  Future<void> setTaskDone(
    int index,
    bool done, {
    DateTime? now,
    String? expectedText,
  });
  Future<void> removeTask(int index, {DateTime? now, String? expectedText});

  /// True when earlier days hold unfinished tasks or legacy global todos exist.
  bool needsRollover(DateTime now);

  /// Moves unfinished earlier tasks and legacy todos into today's list.
  Future<void> rollover(DateTime now);

  /// One atomic write: rollover, dayStartedOn = today, nextPrompt = now + interval.
  Future<void> startDay(DateTime now);
  Future<void> scheduleNext();
  Future<void> setInterval(int minutes);

  /// Persists the Appearance choice (one write; rolls back on failure).
  Future<void> setThemeMode(ThemeChoice mode);
  String dailyText(String day);
  String dailyBullets(String day);
  String dailyJson(String day);
}
