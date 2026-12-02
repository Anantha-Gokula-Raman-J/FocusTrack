import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/activity_repository.dart';
import '../domain/date_labels.dart';
import '../domain/day_stats.dart';
import '../domain/todo_item.dart';
import '../platform/windows_desktop.dart';

/// Owns workflow state and input controllers; never owns a BuildContext.
class WorkspaceController extends ChangeNotifier {
  WorkspaceController(
    this.store, {
    required this.onMessage,
    required this.beforePrompt,
    this.desktop = const WindowsDesktop(),
    this.themeMode,
  });
  final void Function(String) onMessage;
  final VoidCallback beforePrompt;
  final WindowsDesktop desktop;

  /// The MaterialApp theme mode owned by the app root (null in tests that
  /// host the shell without one). Updated only after a successful write.
  final ValueNotifier<ThemeMode>? themeMode;

  /// Stored Appearance choice -> MaterialApp theme mode.
  static ThemeMode themeModeOf(ThemeChoice choice) => switch (choice) {
    ThemeChoice.light => ThemeMode.light,
    ThemeChoice.dark => ThemeMode.dark,
    ThemeChoice.system => ThemeMode.system,
  };

  /// The persisted Appearance choice (selected card on Preferences).
  ThemeChoice get themeChoice => store.themeMode;
  bool _disposed = false;
  bool get mounted => !_disposed;
  void update(VoidCallback change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  String get today => dayKey(DateTime.now());

  /// Today's task list; the only list the dashboard and popup edit.
  List<TodoItem> get todayTasks => store.tasksForDay(today);

  String get countdown {
    final minutes = store.nextPrompt.difference(DateTime.now()).inMinutes;
    return minutes < 1 ? 'Due now' : 'In ${minutes + 1} min';
  }

  /// "14:30": time of the next check-in.
  String get nextCheckIn => timeLabel(store.nextPrompt.toIso8601String());

  /// Share of the current interval already elapsed (check-in ring).
  double get checkInProgress => checkInFraction(
    now: DateTime.now(),
    next: store.nextPrompt,
    interval: store.interval,
  );

  /// Done/total of [day]'s list.
  TaskProgress progressOn(String day) =>
      TaskProgress.of(store.tasksForDay(day));
  TaskProgress get todayProgress => progressOn(today);

  /// Notes logged on [day].
  int notesOn(String day) => store.activitiesForDay(day).length;

  /// Monday to Sunday of the current week (week strip).
  List<String> get thisWeek => weekOf(today);

  /// The last seven days ending today, oldest first (notes mini chart).
  List<String> get lastSevenDays => daysEnding(today, 7);

  /// Days with unfinished tasks or carried-forward history (heatmap dots).
  Set<String> get attentionDays => attentionDaysOf({
    for (final day in store.taskDays) day: store.tasksForDay(day),
  });

  /// First day of the month the Days heatmap shows; follows `selected` until
  /// the user pages to another month.
  DateTime? _month;
  DateTime get shownMonth {
    final day = DateTime.parse(selected);
    return _month ?? DateTime(day.year, day.month);
  }

  /// The heatmap never pages past the current month.
  bool get canShowNextMonth {
    final now = DateTime.now();
    return shownMonth.isBefore(DateTime(now.year, now.month));
  }

  void shiftMonth(int months) {
    final month = shownMonth;
    final target = DateTime(month.year, month.month + months);
    final now = DateTime.now();
    if (target.isAfter(DateTime(now.year, now.month))) return;
    update(() => _month = target);
  }

  /// Select [day] on the Days page; the heatmap jumps to its month.
  void selectDay(String day) => update(() {
    selected = day;
    _month = null;
  });

  /// Open the Days page on [day] (week strip).
  void openDay(String day) => update(() {
    page = 1;
    error = null;
    selected = day;
    _month = null;
  });

  /// Popup task chip: start the note with the task's text.
  void prefillNote(String text) => update(() {
    promptNote.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  });

  final ActivityRepository store;
  final note = TextEditingController();
  final promptNote = TextEditingController();
  final task = TextEditingController();
  final customInterval = TextEditingController();

  /// Days search box text; [filter] mirrors it.
  final search = TextEditingController();
  Timer? timer;
  bool prompt = false, busy = false, startup = false;
  bool reviewingTasks = false;
  String? intervalError;
  String? error;
  String selected = dayKey(DateTime.now());
  int page = 0;
  String filter = '';
  DateTime lastDay = DateTime.now();

  /// Waits for the next frame so the page is drawn before the native window
  /// call, but never forever: Flutter pauses frames while the window is
  /// minimized (Win+M), and the native call that follows is what restores it.
  static Future<void> _nextFrame() => WidgetsBinding.instance.endOfFrame
      .timeout(const Duration(milliseconds: 300), onTimeout: () {});

  void initialize() {
    customInterval.text = store.intervalMinutes.toString();
    desktop.listen((event) async {
      if (event == DesktopEvent.skip) await dismiss();
      if (event == DesktopEvent.logNow) await showPrompt();
      if (event == DesktopEvent.open) {
        if (prompt) await dismiss();
        if (prompt || busy || !mounted) return;
        update(() => page = 0);
        await _nextFrame();
        await desktop.openDashboard();
      }
      if (event == DesktopEvent.quit && !busy) await desktop.quit();
    });
    initializeStartup();
    _syncTitleBar(store.themeMode);
    timer = Timer.periodic(const Duration(seconds: 10), (_) => tick());
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => startDayIfNeeded())
      ..ensureVisualUpdate();
    if (store.recoveryMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => message(store.recoveryMessage!),
      );
    }
  }

  /// One 10-second timer step: midnight roll of `selected`, start of day,
  /// then the overdue reminder (never on a tick where the day is not started).
  Future<void> tick() async {
    if (!mounted) return;
    if (dayKey(lastDay) != dayKey(DateTime.now())) {
      if (selected == dayKey(lastDay)) selected = dayKey(DateTime.now());
      lastDay = DateTime.now();
    }
    update(() {});
    final openedBefore = _dayOpened;
    await startDayIfNeeded();
    // No popup on the tick that opened the dashboard, nor before the day has
    // started or its dashboard was opened (failed write: reminders continue).
    if (!mounted || _dayOpened != openedBefore) return;
    final day = today;
    if (store.dayStartedOn != day && _dayOpened != day) return;
    if (!prompt && !busy && !DateTime.now().isBefore(store.nextPrompt))
      await showPrompt();
  }

  /// Day whose start-of-day dashboard this process already opened. In memory
  /// only, so a failing startDay write still opens the dashboard once a day.
  String? _dayOpened;
  bool _rollingOver = false;

  /// First run on a new local day: roll tasks over, record the day, schedule
  /// the next reminder and open the dashboard on Today instead of the popup.
  /// An open popup or a busy save postpones it to a later tick; meanwhile
  /// (and on an already-started day) pending rollover runs in the background.
  /// The dashboard opens once per day even when the write fails (its error is
  /// shown there); the write is retried on later ticks without reopening.
  Future<void> startDayIfNeeded() async {
    if (!mounted || busy) return;
    final now = DateTime.now();
    final day = dayKey(now);
    if (store.dayStartedOn == day || prompt) {
      if (store.needsRollover(now)) await _rolloverInBackground(now);
      return;
    }
    await save(() => store.startDay(now));
    if (!mounted || _dayOpened == day) return;
    _dayOpened = day;
    update(() => page = 0);
    await _nextFrame();
    await desktop.openDashboard();
  }

  /// Housekeeping write outside [save]: never sets busy or touches `error`
  /// (an open popup keeps its state); a failure is retried on the next tick.
  /// Store writes are queued, so a user command issued meanwhile runs after.
  Future<void> _rolloverInBackground(DateTime now) async {
    if (_rollingOver) return;
    _rollingOver = true;
    try {
      await store.rollover(now);
      if (mounted) update(() {});
    } catch (_) {
      // Retried on the next tick; the data stays safe on disk.
    } finally {
      _rollingOver = false;
    }
  }

  Future<void> initializeStartup() async {
    try {
      var enabled = await desktop.startupEnabled();
      if (enabled) await desktop.setStartup(true);
      if (!store.startupInitialized) {
        await desktop.setStartup(true);
        enabled = true;
        await store.markStartupInitialized();
      }
      if (mounted) update(() => startup = enabled);
    } catch (e) {
      if (mounted) message('Startup could not be enabled: $e');
    }
  }

  void dispose() {
    customInterval.dispose();
    search.dispose();
    timer?.cancel();
    note.dispose();
    promptNote.dispose();
    task.dispose();
    desktop.listen(null);
    _disposed = true;
    super.dispose();
  }

  void message(String text) {
    if (mounted) onMessage(text);
  }

  Future<bool> save(Future<void> Function() operation) async {
    if (busy) return false;
    update(() {
      busy = true;
      error = null;
    });
    try {
      await operation();
      if (mounted) update(() {});
      return true;
    } catch (e) {
      if (mounted)
        update(
          () => error = e is TaskListChanged
              ? TaskListChanged.message
              : 'Could not save. Your input is still here. $e',
        );
      return false;
    } finally {
      if (mounted) update(() => busy = false);
    }
  }

  Future<void> showPrompt() async {
    if (prompt || busy) return;
    beforePrompt();
    update(() {
      prompt = true;
      reviewingTasks = false;
      error = null;
    });
    await _nextFrame();
    await desktop.showPrompt();
  }

  Future<void> dismiss() async {
    if (busy) return;
    if (!reviewingTasks && !await save(store.scheduleNext)) return;
    promptNote.clear();
    await desktop.dismiss();
    if (mounted)
      update(() {
        prompt = false;
        reviewingTasks = false;
      });
  }

  Future<void> logNote({bool fromPrompt = false}) async {
    final controller = fromPrompt ? promptNote : note;
    if (controller.text.trim().isEmpty) {
      update(() => error = 'Add a few words about your current work.');
      return;
    }
    final at = DateTime.now();
    final text = controller.text.trim();
    final success = await save(
      () => store.log(text, at: at, reschedule: fromPrompt),
    );
    if (!success) return;
    controller.clear();
    update(() {
      selected = dayKey(at);
      if (fromPrompt) reviewingTasks = true;
    });
    if (mounted && !fromPrompt) message('Activity saved to your day.');
  }

  Future<void> addTask() async {
    if (task.text.trim().isEmpty) return;
    final text = task.text.trim();
    if (await save(() => store.addTask(text))) task.clear();
  }

  /// [day] and [expected] are what the view showed at [index]. The command is
  /// refused (error shown, nothing written) when today or the item changed.
  Future<void> setTaskDone(
    String day,
    int index,
    TodoItem expected,
    bool done,
  ) async {
    if (!_stillShown(day, index, expected)) return;
    await save(
      () => store.setTaskDone(index, done, expectedText: expected.text),
    );
  }

  Future<void> removeTask(String day, int index, TodoItem expected) async {
    if (!_stillShown(day, index, expected)) return;
    await save(() => store.removeTask(index, expectedText: expected.text));
  }

  bool _stillShown(String day, int index, TodoItem expected) {
    final tasks = todayTasks;
    if (day == today &&
        index >= 0 &&
        index < tasks.length &&
        tasks[index].text == expected.text) {
      return true;
    }
    update(() => error = TaskListChanged.message);
    return false;
  }

  /// [save] for Preferences settings: a failure is also announced as a
  /// message (snackbar over the page column), because the page is long and
  /// the control the user just used may be far from any inline error.
  /// Preferences shows no inline errorView, so the error appears once.
  Future<bool> saveSetting(Future<void> Function() operation) async {
    if (busy) return false;
    final saved = await save(operation);
    if (!saved && error != null) message(error!);
    return saved;
  }

  Future<void> setStartup(bool value) async {
    if (await saveSetting(() => desktop.setStartup(value))) {
      update(() => startup = value);
    }
  }

  /// Appearance: persist first, then apply to the app and the title bar. A
  /// failed write keeps the previous mode and shows the error (via [save]).
  Future<void> setThemeMode(ThemeChoice choice) async {
    if (await saveSetting(() => store.setThemeMode(choice))) {
      themeMode?.value = themeModeOf(choice);
      await _syncTitleBar(choice);
      message('Theme updated.');
    }
  }

  /// Title-bar colour is cosmetic: a native failure never blocks the app.
  Future<void> _syncTitleBar(ThemeChoice choice) async {
    try {
      await desktop.setTheme(choice.name);
    } catch (_) {
      // Older runners or tests without a native handler: keep going.
    }
  }

  void applyCustomInterval() {
    final minutes = int.tryParse(customInterval.text);
    if (minutes == null || minutes < 1 || minutes > 1440) {
      update(() => intervalError = 'Enter a value from 1 to 1440.');
      return;
    }
    updateInterval(minutes);
  }

  Future<void> copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) message('Copied to clipboard.');
  }

  Future<void> updateInterval(int minutes) async {
    if (await saveSetting(() => store.setInterval(minutes))) {
      customInterval.text = minutes.toString();
      update(() => intervalError = null);
      message('Check-ins updated. The next one is in $minutes minutes.');
    }
  }
}
