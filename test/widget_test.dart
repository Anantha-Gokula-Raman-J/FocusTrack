import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/domain/theme_choice.dart';
import 'package:focustrack/domain/todo_item.dart';
import 'package:focustrack/store.dart';

void main() {
  late Directory directory;
  late FocusTrackStore store;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('focustrack-test-');
    store = FocusTrackStore(directory);
    await store.load();
  });
  tearDown(() async {
    await directory.delete(recursive: true);
  });
  test(
    'Groups local dates across midnight and preserves multiline Unicode',
    () async {
      await store.log(
        'Review engineer work\nPlan next sprint ✓',
        at: DateTime(2026, 11, 1, 23, 59),
      );
      await store.log('Morning sync', at: DateTime(2026, 11, 2, 0, 1));
      final reloaded = FocusTrackStore(directory);
      await reloaded.load();
      expect(reloaded.entries('2026-11-01').single['text'], contains('✓'));
      expect(reloaded.entries('2026-11-02').length, 1);
      expect(reloaded.dailyText('2026-11-01'), contains('23:59'));
    },
  );
  test('Skip advances next prompt without creating an activity', () async {
    await store.scheduleNext();
    expect(store.days, isEmpty);
    expect(
      store.nextPrompt.difference(DateTime.now()).inMinutes,
      inInclusiveRange(59, 60),
    );
  });
  test('Task completion survives restart', () async {
    await store.change(
      () => store.todos.add({'text': 'Review PR', 'done': false}),
    );
    await store.change(() => store.todos[0]['done'] = true);
    final reloaded = FocusTrackStore(directory);
    await reloaded.load();
    expect(reloaded.todos.single['done'], true);
  });
  test('Legacy global todos move into today on start of day', () async {
    final now = DateTime(2026, 12, 1, 9);
    await File(store.path).writeAsString(
      jsonEncode({
        'version': 1,
        'days': <String, dynamic>{},
        'todos': [
          {'text': 'Legacy open', 'done': false},
          {'text': 'Legacy done', 'done': true},
        ],
        'intervalMinutes': 30,
        'nextPrompt': DateTime(2026, 11, 30, 18).toIso8601String(),
      }),
    );
    final legacy = FocusTrackStore(directory);
    await legacy.load();
    expect(legacy.taskDays, isEmpty);
    expect(legacy.dayStartedOn, isNull);
    expect(legacy.needsRollover(now), true);
    await legacy.startDay(now);
    final reloaded = FocusTrackStore(directory);
    await reloaded.load();
    final today = reloaded.tasksForDay('2026-12-01');
    expect(today.map((t) => t.text), ['Legacy open', 'Legacy done']);
    expect(today.map((t) => t.done), [false, true]);
    expect(today.every((t) => t.carriedFrom == null), true);
    expect(reloaded.todos, isEmpty);
    expect(reloaded.dayStartedOn, '2026-12-01');
    expect(reloaded.nextPrompt, now.add(const Duration(minutes: 30)));
    expect(reloaded.needsRollover(now), false);
  });
  test('Rollover moves unfinished tasks from every earlier day once', () async {
    final now = DateTime(2026, 12, 1, 9);
    await store.change(
      () => store.data['taskDays'] = <String, dynamic>{
        '2026-11-30': [
          {'text': 'C', 'done': false},
          {'text': 'D', 'done': false, 'carriedFrom': '2026-11-20'},
        ],
        '2026-11-27': [
          {'text': 'A', 'done': false},
          {'text': 'B', 'done': true},
        ],
        '2026-12-01': [
          {'text': 'E', 'done': false},
        ],
      },
    );
    expect(store.needsRollover(now), true);
    await store.rollover(now);
    final today = store.tasksForDay('2026-12-01');
    expect(today.map((t) => t.text), ['E', 'A', 'C', 'D']);
    expect(today.map((t) => t.carriedFrom), [
      null,
      '2026-11-27',
      '2026-11-30',
      '2026-11-20',
    ]);
    expect(store.tasksForDay('2026-11-27').single.text, 'B');
    expect(store.taskDays, isNot(contains('2026-11-30')));
    expect(store.needsRollover(now), false);
    final once = store.json;
    await store.rollover(now);
    expect(store.json, once);
    final reloaded = FocusTrackStore(directory);
    await reloaded.load();
    expect(reloaded.json, once);
  });
  test('An already-carried task keeps its first origin', () async {
    await store.addTask('Carry me', now: DateTime(2026, 11, 28, 9));
    await store.rollover(DateTime(2026, 11, 29, 9));
    expect(store.tasksForDay('2026-11-29').single.carriedFrom, '2026-11-28');
    await store.rollover(DateTime(2026, 12, 1, 9));
    expect(store.tasksForDay('2026-11-29'), isEmpty);
    final carried = store.tasksForDay('2026-12-01').single;
    expect(carried.text, 'Carry me');
    expect(carried.carriedFrom, '2026-11-28');
  });
  test('Task commands edit only the given day', () async {
    final today = DateTime(2026, 12, 1, 9);
    await store.addTask('Yesterday', now: DateTime(2026, 11, 30, 9));
    await store.setTaskDone(0, true, now: DateTime(2026, 11, 30, 9));
    await store.addTask('  Today  ', now: today);
    await store.setTaskDone(0, true, now: today);
    expect(store.tasksForDay('2026-12-01').single.text, 'Today');
    expect(store.tasksForDay('2026-12-01').single.done, true);
    expect(store.tasksForDay('2026-11-30').single.text, 'Yesterday');
    await store.removeTask(0, now: today);
    expect(store.taskDays, ['2026-11-30']);
    await expectLater(store.setTaskDone(0, true, now: today), throwsRangeError);
    expect(store.tasksForDay('2026-11-30').single.done, true);
  });
  test('Start of day is atomic when the write fails', () async {
    await store.addTask('Open item', now: DateTime(2026, 11, 30, 9));
    await store.change(() => store.todos.add({'text': 'Old', 'done': false}));
    final before = store.json;
    await Directory('${store.path}.tmp').create();
    await expectLater(
      store.startDay(DateTime(2026, 12, 1, 9)),
      throwsA(isA<FileSystemException>()),
    );
    expect(store.json, before);
    expect(store.dayStartedOn, isNull);
    expect(store.tasksForDay('2026-12-01'), isEmpty);
    expect(store.todos.single['text'], 'Old');
    await Directory('${store.path}.tmp').delete();
    await store.startDay(DateTime(2026, 12, 1, 9));
    expect(store.tasksForDay('2026-12-01').length, 2);
  });
  test('Malformed taskDays or dayStartedOn take the corruption path', () async {
    for (final bad in <Map<String, dynamic>>[
      {'taskDays': []},
      {
        'taskDays': {
          '2026-12-01': [
            {'text': 'x', 'done': 'no'},
          ],
        },
      },
      {
        'taskDays': {
          '2026-12-01': [
            {'text': 'x', 'done': false, 'carriedFrom': 5},
          ],
        },
      },
      {
        'taskDays': {'yesterday': <dynamic>[]},
      },
      {'dayStartedOn': 20261201},
    ]) {
      final dir = await Directory.systemTemp.createTemp('focustrack-bad-');
      try {
        final file = FocusTrackStore(dir);
        await File(file.path).writeAsString(jsonEncode({...file.data, ...bad}));
        await expectLater(file.load(), throwsFormatException);
      } finally {
        await dir.delete(recursive: true);
      }
    }
  });
  test('TodoItem omits carriedFrom when absent', () {
    expect(const TodoItem(text: 'a', done: false).toJson(), {
      'text': 'a',
      'done': false,
    });
    expect(
      TodoItem.fromJson({
        'text': 'a',
        'done': true,
        'carriedFrom': '2026-11-30',
      }).toJson(),
      {'text': 'a', 'done': true, 'carriedFrom': '2026-11-30'},
    );
  });
  test('Concurrent requests are serialized without losing entries', () async {
    await Future.wait(
      List.generate(20, (i) => store.log('Task $i', at: DateTime(2026, 11, 1))),
    );
    final reloaded = FocusTrackStore(directory);
    await reloaded.load();
    expect(reloaded.entries('2026-11-01').length, 20);
  });
  test('Damaged JSON restores backup and preserves damaged original', () async {
    await store.log('First');
    await store.log('Second');
    await File(store.path).writeAsString('broken');
    final reloaded = FocusTrackStore(directory);
    await reloaded.load();
    expect(reloaded.entries(dayKey(DateTime.now())).length, 1);
    expect(reloaded.recoveryMessage, isNotNull);
    expect(
      directory.listSync().any((file) => file.path.contains('.damaged-')),
      true,
    );
  });
  test(
    'A read-only data file fails visibly; clearing it lets the retry save',
    () async {
      Future<void> readOnly(String path, bool on) async {
        final result = await Process.run('attrib', [on ? '+R' : '-R', path]);
        expect(result.exitCode, 0);
      }

      final today = dayKey(DateTime.now());
      await store.log('First');
      await store.log('Second'); // creates .bak
      await readOnly(store.path, true);
      await expectLater(
        store.log('Third'),
        throwsA(isA<FileSystemException>()),
      );
      expect(store.entries(today), hasLength(2)); // rolled back
      await readOnly(store.path, false);
      // Regression: the failed save used File.copy, which left .bak read-only
      // and failed every later save.
      await store.log('Third');
      await store.log('Fourth');
      final saved = jsonDecode(await File(store.path).readAsString());
      expect((saved['days'][today] as List).map((e) => e['text']), [
        'First',
        'Second',
        'Third',
        'Fourth',
      ]);
      final backup = jsonDecode(await File('${store.path}.bak').readAsString());
      expect(backup['days'][today], hasLength(3));
      // A read-only .bak (left by an older build) never blocks saving.
      await readOnly('${store.path}.bak', true);
      await store.log('Fifth');
      expect(store.entries(today), hasLength(5));
      await readOnly('${store.path}.bak', false);
    },
    testOn: 'windows',
  );
  test('Empty notes rejected', () {
    expect(() => store.log('  '), throwsArgumentError);
  });
  test('FocusTrack migration preserves original notes and never overwrites new data', () async {
    final legacy = Directory(
      '${directory.path}${Platform.pathSeparator}Daymark',
    );
    await legacy.create();
    final original = File(
      '${legacy.path}${Platform.pathSeparator}daymark.json',
    );
    await original.writeAsString(store.json);
    await File('${original.path}.bak').writeAsString(store.json);
    await migrateLegacyData(directory);
    final current = FocusTrackStore(
      Directory('${directory.path}${Platform.pathSeparator}FocusTrack'),
    );
    await current.load();
    await current.log('New FocusTrack note');
    await migrateLegacyData(directory);
    final reloaded = FocusTrackStore(current.directory);
    await reloaded.load();
    expect(
      reloaded.entries(dayKey(DateTime.now())).single['text'],
      'New FocusTrack note',
    );
    expect(await original.readAsString(), store.json);
    expect(await File('${current.path}.bak').exists(), true);
  });
  test('Intervals persist, reschedule and support older data', () async {
    expect(store.intervalMinutes, 60);
    for (final minutes in [10, 30, 45, 60, 17]) {
      await store.setInterval(minutes);
      await store.scheduleNext();
      expect(
        store.nextPrompt.difference(DateTime.now()).inSeconds,
        inInclusiveRange(minutes * 60 - 2, minutes * 60),
      );
      final reloaded = FocusTrackStore(directory);
      await reloaded.load();
      expect(reloaded.intervalMinutes, minutes);
    }
    await store.change(() => store.data.remove('intervalMinutes'));
    final legacy = FocusTrackStore(directory);
    await legacy.load();
    expect(legacy.intervalMinutes, 60);
    expect(() => store.setInterval(0), throwsArgumentError);
    expect(() => store.setInterval(1441), throwsArgumentError);
  });

  test(
    'Theme mode round-trips; absent or invalid values read as system',
    () async {
      expect(store.themeMode, ThemeChoice.system);
      expect(store.data.containsKey('themeMode'), false);
      for (final choice in [
        ThemeChoice.dark,
        ThemeChoice.light,
        ThemeChoice.system,
      ]) {
        await store.setThemeMode(choice);
        final raw = jsonDecode(await File(store.path).readAsString());
        expect(raw['themeMode'], choice.name);
        expect(raw['version'], 1);
        final reloaded = FocusTrackStore(directory);
        await reloaded.load();
        expect(reloaded.themeMode, choice);
      }
      // Unknown strings and wrong types never fail the load.
      for (final invalid in ['sepia', 3, true, null]) {
        final raw = jsonDecode(await File(store.path).readAsString()) as Map;
        raw['themeMode'] = invalid;
        await File(store.path).writeAsString(jsonEncode(raw));
        final reloaded = FocusTrackStore(directory);
        await reloaded.load();
        expect(reloaded.recoveryMessage, isNull);
        expect(reloaded.themeMode, ThemeChoice.system);
      }
    },
  );

  test('A failed theme write keeps the previous mode', () async {
    await store.setThemeMode(ThemeChoice.dark);
    await Directory('${store.path}.tmp').create();
    await expectLater(
      store.setThemeMode(ThemeChoice.light),
      throwsA(isA<FileSystemException>()),
    );
    expect(store.themeMode, ThemeChoice.dark);
    await Directory('${store.path}.tmp').delete();
    final reloaded = FocusTrackStore(directory);
    await reloaded.load();
    expect(reloaded.themeMode, ThemeChoice.dark);
  });
}
