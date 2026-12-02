import 'dart:convert';
import 'dart:io';

import '../domain/date_labels.dart';
import '../domain/activity_entry.dart';
import '../domain/todo_item.dart';
import '../domain/activity_repository.dart';
import '../domain/report_formatter.dart';

class FocusTrackStore implements ActivityRepository {
  FocusTrackStore(this.directory);
  final Directory directory;
  Map<String, dynamic> data = {
    'version': 1,
    'days': <String, dynamic>{},
    'todos': <dynamic>[],
    'intervalMinutes': 60,
    'nextPrompt': DateTime.now()
        .add(const Duration(hours: 1))
        .toIso8601String(),
  };
  String? recoveryMessage;
  Future<void> _pending = Future.value();
  Map<String, dynamic> get days => data['days'] as Map<String, dynamic>;
  List<dynamic> get todos => data['todos'] as List<dynamic>;
  List<dynamic> entries(String day) => (days[day] as List<dynamic>?) ?? [];
  DateTime get nextPrompt => DateTime.parse(data['nextPrompt'] as String);
  int get intervalMinutes => data['intervalMinutes'] as int? ?? 60;
  Duration get interval => Duration(minutes: intervalMinutes);
  String get path =>
      '${directory.path}${Platform.pathSeparator}focustrack.json';
  String get json => const JsonEncoder.withIndent('  ').convert(data);

  final _reports = const ReportFormatter();
  static final _dayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  String get directoryPath => directory.path;
  Iterable<String> get activityDays => days.keys;
  List<ActivityEntry> activitiesForDay(String day) => List.unmodifiable(
    entries(day)
        .map((e) => ActivityEntry.fromJson(Map<String, dynamic>.from(e))),
  );
  List<TodoItem> tasksForDay(String day) => List.unmodifiable(
    ((data['taskDays'] as Map<String, dynamic>?)?[day] as List<dynamic>? ??
            const <dynamic>[])
        .map((e) => TodoItem.fromJson(Map<String, dynamic>.from(e))),
  );
  Iterable<String> get taskDays =>
      (data['taskDays'] as Map<String, dynamic>?)?.keys ?? const <String>[];
  String? get dayStartedOn => data['dayStartedOn'] as String?;
  bool get startupInitialized => data['startupInitialized'] == true;
  @override
  ThemeChoice get themeMode => ThemeChoice.parse(data['themeMode']);
  Future<void> markStartupInitialized() =>
      change(() => data['startupInitialized'] = true);

  Map<String, dynamic> get _taskDays =>
      data.putIfAbsent('taskDays', () => <String, dynamic>{})
          as Map<String, dynamic>;
  List<dynamic> _taskList(String day) {
    final list = _taskDays[day];
    if (list == null) throw RangeError('No tasks for $day');
    return list as List<dynamic>;
  }

  Future<void> addTask(String text, {DateTime? now}) {
    if (text.trim().isEmpty) throw ArgumentError('Task cannot be empty');
    final day = dayKey(now ?? DateTime.now());
    return change(
      () => _taskDays[day] = <dynamic>[
        ...?_taskDays[day] as List?,
        TodoItem(text: text.trim(), done: false).toJson(),
      ],
    );
  }

  /// Today's list, after checking that [index] still holds [expectedText].
  List<dynamic> _checkedList(String day, int index, String? expectedText) {
    if (expectedText == null) return _taskList(day);
    final list = _taskDays[day];
    if (list is! List ||
        index < 0 ||
        index >= list.length ||
        list[index]['text'] != expectedText) {
      throw const TaskListChanged();
    }
    return list;
  }

  Future<void> setTaskDone(
    int index,
    bool done, {
    DateTime? now,
    String? expectedText,
  }) {
    final day = dayKey(now ?? DateTime.now());
    return change(
      () => _checkedList(day, index, expectedText)[index]['done'] = done,
    );
  }

  Future<void> removeTask(int index, {DateTime? now, String? expectedText}) {
    final day = dayKey(now ?? DateTime.now());
    return change(() {
      final list = _checkedList(day, index, expectedText)..removeAt(index);
      if (list.isEmpty) _taskDays.remove(day);
    });
  }

  bool needsRollover(DateTime now) {
    if (todos.isNotEmpty) return true;
    final today = dayKey(now);
    final taskDays = data['taskDays'] as Map<String, dynamic>?;
    if (taskDays == null) return false;
    return taskDays.entries.any(
      (day) =>
          day.key.compareTo(today) < 0 &&
          (day.value as List).any((task) => task['done'] != true),
    );
  }

  Future<void> rollover(DateTime now) => change(() => _rollover(now));

  Future<void> startDay(DateTime now) => change(() {
    _rollover(now);
    data['dayStartedOn'] = dayKey(now);
    data['nextPrompt'] = now.add(interval).toIso8601String();
  });

  /// Moves legacy global todos (all of them, origin unknown -> carriedFrom
  /// null) and every unfinished task from days before today into today's
  /// list, appended after today's existing tasks, oldest day first. Finished
  /// tasks stay on their day; emptied days are dropped. Idempotent.
  void _rollover(DateTime now) {
    final today = dayKey(now);
    final taskDays = _taskDays;
    final moved = <dynamic>[
      for (final todo in todos) Map<String, dynamic>.from(todo as Map),
    ];
    final earlier =
        taskDays.keys.where((day) => day.compareTo(today) < 0).toList()..sort();
    for (final day in earlier) {
      final kept = <dynamic>[];
      for (final task in taskDays[day] as List) {
        final copy = Map<String, dynamic>.from(task as Map);
        if (copy['done'] == true) {
          kept.add(copy);
        } else {
          copy['carriedFrom'] ??= day;
          moved.add(copy);
        }
      }
      if (kept.isEmpty) {
        taskDays.remove(day);
      } else {
        taskDays[day] = kept;
      }
    }
    if (moved.isNotEmpty) {
      taskDays[today] = <dynamic>[...?taskDays[today] as List?, ...moved];
    }
    data['todos'] = <dynamic>[];
  }

  Future<void> load() async {
    await directory.create(recursive: true);
    final file = File(path);
    if (!await file.exists()) return;
    try {
      data = _decode(await file.readAsString());
    } catch (_) {
      // Preserve damaged input before recovering; never silently overwrite it.
      await file.copy('$path.damaged-${DateTime.now().millisecondsSinceEpoch}');
      final backup = File('$path.bak');
      if (await backup.exists()) {
        data = _decode(await backup.readAsString());
        recoveryMessage = 'Recovered your previous backup. The damaged file was preserved in the data folder.';
      } else {
        throw const FormatException(
          'The data file is damaged. It has been preserved in the data folder.',
        );
      }
    }
  }

  Map<String, dynamic> _decode(String source) {
    final value = jsonDecode(source) as Map<String, dynamic>;
    if (value['version'] != 1 ||
        value['days'] is! Map<String, dynamic> ||
        value['todos'] is! List) {
      throw const FormatException('Unsupported data format');
    }
    DateTime.parse(value['nextPrompt'] as String);
    final minutes = value['intervalMinutes'] ?? 60;
    if (minutes is! int || minutes < 1 || minutes > 1440) {
      throw const FormatException('Invalid check-in interval');
    }
    value['intervalMinutes'] = minutes;
    for (final entries in (value['days'] as Map).values) {
      for (final entry in entries as List) {
        if (entry['text'] is! String)
          throw const FormatException('Invalid entry');
        DateTime.parse(entry['at'] as String);
      }
    }
    for (final todo in value['todos'] as List) {
      if (todo['text'] is! String || todo['done'] is! bool)
        throw const FormatException('Invalid task');
    }
    // Additive v1 keys: absent in files written before day-wise tasks.
    final taskDays = value['taskDays'];
    if (taskDays != null) {
      if (taskDays is! Map<String, dynamic>) {
        throw const FormatException('Invalid task days');
      }
      for (final day in taskDays.entries) {
        if (!_dayPattern.hasMatch(day.key) || day.value is! List) {
          throw const FormatException('Invalid task days');
        }
        for (final task in day.value as List) {
          final carriedFrom = task is Map ? task['carriedFrom'] : null;
          if (task is! Map<String, dynamic> ||
              task['text'] is! String ||
              task['done'] is! bool ||
              (carriedFrom != null &&
                  (carriedFrom is! String ||
                      !_dayPattern.hasMatch(carriedFrom)))) {
            throw const FormatException('Invalid task');
          }
        }
      }
    }
    final started = value['dayStartedOn'];
    if (started != null &&
        (started is! String || !_dayPattern.hasMatch(started))) {
      throw const FormatException('Invalid start-of-day marker');
    }
    // `themeMode` (additive) is never a load failure: the themeMode getter
    // reads absent or unknown values as system, and the raw value is kept so
    // a newer version's choice survives a rewrite by this one.
    return value;
  }

  Future<void> change(void Function() update) {
    final operation = _pending.then((_) async {
      final previous = jsonEncode(data);
      try {
        update();
        final temporary = File('$path.tmp');
        await temporary.writeAsString(json, flush: true);
        final file = File(path);
        if (await file.exists()) await _backUp(file);
        await temporary.rename(path);
      } catch (_) {
        data = jsonDecode(previous) as Map<String, dynamic>;
        rethrow;
      }
    });
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return operation;
  }

  /// Best-effort copy of the current primary to `.bak`. The bytes are
  /// rewritten rather than `File.copy`d: a copy carries a read-only attribute
  /// over, and a read-only `.bak` made every later save fail even after the
  /// primary was writable again. If the backup cannot be written the previous
  /// `.bak` stays and the save continues; the primary replace decides.
  Future<void> _backUp(File primary) async {
    try {
      final bytes = await primary.readAsBytes();
      await File('$path.bak').writeAsBytes(bytes, flush: true);
    } on FileSystemException {
      // Keep the older backup; never block saving the user's notes on it.
    }
  }

  Future<void> log(String text, {DateTime? at, bool reschedule = false}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty)
      throw ArgumentError('Write a short note before logging.');
    final time = at ?? DateTime.now();
    return change(() {
      final list = days.putIfAbsent(dayKey(time), () => <dynamic>[]) as List;
      list.add(ActivityEntry(at: time, text: trimmed).toJson());
      if (reschedule) data['nextPrompt'] = time.add(interval).toIso8601String();
    });
  }

  Future<void> scheduleNext() => change(
    () => data['nextPrompt'] = DateTime.now().add(interval).toIso8601String(),
  );
  Future<void> setInterval(int minutes) {
    if (minutes < 1 || minutes > 1440) {
      throw ArgumentError('Enter whole minutes from 1 to 1440.');
    }
    return change(() {
      data['intervalMinutes'] = minutes;
      data['nextPrompt'] = DateTime.now().add(interval).toIso8601String();
    });
  }

  @override
  Future<void> setThemeMode(ThemeChoice mode) =>
      change(() => data['themeMode'] = mode.name);

  String dailyJson(String day) => _reports.json(day, activitiesForDay(day));
  String dailyBullets(String day) => _reports.bullets(activitiesForDay(day));
  String dailyText(String day) => _reports.text(day, activitiesForDay(day));
}
