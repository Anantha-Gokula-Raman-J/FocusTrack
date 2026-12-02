import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/application/workspace_controller.dart';
import 'package:focustrack/data/activity_store.dart';
import 'package:focustrack/domain/activity_repository.dart';
import 'package:focustrack/domain/date_labels.dart';
import 'package:focustrack/platform/windows_desktop.dart';

class TestDesktop extends WindowsDesktop {
  TestDesktop();
  final calls = <String>[];
  @override
  void listen(Future<void> Function(DesktopEvent)? handler) {}
  @override
  Future<void> openDashboard() async => calls.add('open');
  @override
  Future<void> showPrompt() async => calls.add('prompt');
  @override
  Future<void> dismiss() async => calls.add('dismiss');
  @override
  Future<bool> startupEnabled() async => true;
  final startupCalls = <bool>[];
  @override
  Future<void> setStartup(bool enabled) async => startupCalls.add(enabled);
  final themeCalls = <String>[];
  @override
  Future<void> setTheme(String mode) async => themeCalls.add(mode);
}

/// Runs [future] to completion inside testWidgets: real time lets file I/O
/// finish and pumps deliver frames for `endOfFrame`.
Future<void> drive(WidgetTester tester, Future<void> future) async {
  var done = false;
  Object? failure;
  future.then(
    (_) => done = true,
    onError: (Object e) {
      failure = e;
      done = true;
    },
  );
  for (var i = 0; i < 200 && !done; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  expect(done, true, reason: 'operation did not finish');
  if (failure != null) throw failure!;
}

/// Lets queued post-frame work and file I/O progress for a fixed time.
Future<void> settle(WidgetTester tester, {bool Function()? until}) async {
  for (var i = 0; i < 200 && !(until?.call() ?? false); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
    if (until == null && i >= 30) break;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Failed activity write retains input and rolls back note and deadline',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'focustrack-failure-',
      );
      final store = FocusTrackStore(directory);
      await store.load();
      final deadline = store.nextPrompt;
      final controller = WorkspaceController(
        store,
        onMessage: (_) {},
        beforePrompt: () {},
        desktop: TestDesktop(),
      );
      try {
        // A directory at the temporary-file path deterministically rejects a write.
        await Directory('${store.path}.tmp').create();
        controller.promptNote.text = 'Preserve my note';
        await controller.logNote(fromPrompt: true);
        expect(controller.promptNote.text, 'Preserve my note');
        expect(controller.reviewingTasks, false);
        expect(controller.error, contains('Could not save'));
        expect(store.activitiesForDay(dayKey(DateTime.now())), isEmpty);
        expect(store.nextPrompt, deadline);
        expect(controller.busy, false);
        await Directory('${store.path}.tmp').delete();
        await controller.logNote(fromPrompt: true);
        expect(controller.promptNote.text, isEmpty);
        expect(controller.reviewingTasks, true);
        expect(
          store.activitiesForDay(dayKey(DateTime.now())).single.text,
          'Preserve my note',
        );
      } finally {
        controller.dispose();
        await directory.delete(recursive: true);
      }
    },
  );
  test(
    'Theme choice persists first, then applies; a failed write keeps it',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'focustrack-theme-',
      );
      final store = FocusTrackStore(directory);
      await store.load();
      final desktop = TestDesktop();
      final messages = <String>[];
      final mode = ValueNotifier(ThemeMode.system);
      final controller = WorkspaceController(
        store,
        onMessage: messages.add,
        beforePrompt: () {},
        desktop: desktop,
        themeMode: mode,
      );
      try {
        expect(controller.themeChoice, ThemeChoice.system);
        expect(
          WorkspaceController.themeModeOf(ThemeChoice.light),
          ThemeMode.light,
        );
        await controller.setThemeMode(ThemeChoice.dark);
        expect(mode.value, ThemeMode.dark);
        expect(controller.themeChoice, ThemeChoice.dark);
        expect(desktop.themeCalls, ['dark']);
        expect(messages, ['Theme updated.']);
        expect(controller.busy, false);
        final reloaded = FocusTrackStore(directory);
        await reloaded.load();
        expect(reloaded.themeMode, ThemeChoice.dark);

        // Locked file: no partial state, the old mode stays and the error
        // is shown; the title bar is not touched.
        await Directory('${store.path}.tmp').create();
        await controller.setThemeMode(ThemeChoice.light);
        expect(mode.value, ThemeMode.dark);
        expect(controller.themeChoice, ThemeChoice.dark);
        expect(controller.error, contains('Could not save'));
        expect(desktop.themeCalls, ['dark']);
        // Announced once as a message (Preferences has no inline error).
        expect(messages, hasLength(2));
        expect(messages.last, contains('Could not save'));
        expect(controller.busy, false);
        await Directory('${store.path}.tmp').delete();

        // Busy: refused like every other setting.
        controller.busy = true;
        await controller.setThemeMode(ThemeChoice.light);
        expect(mode.value, ThemeMode.dark);
        expect(messages, hasLength(2)); // no stale error re-announced
        controller.busy = false;

        await controller.setThemeMode(ThemeChoice.system);
        expect(mode.value, ThemeMode.system);
        expect(desktop.themeCalls, ['dark', 'system']);
        expect(controller.error, isNull);
      } finally {
        controller.dispose();
        mode.dispose();
        await directory.delete(recursive: true);
      }
    },
  );
  test('A failing native theme call never fails the theme change', () async {
    final directory = await Directory.systemTemp.createTemp(
      'focustrack-theme-native-',
    );
    final store = FocusTrackStore(directory);
    await store.load();
    final mode = ValueNotifier(ThemeMode.system);
    final controller = WorkspaceController(
      store,
      onMessage: (_) {},
      beforePrompt: () {},
      desktop: _ThemeFailingDesktop(),
      themeMode: mode,
    );
    try {
      await controller.setThemeMode(ThemeChoice.light);
      expect(mode.value, ThemeMode.light);
      expect(store.themeMode, ThemeChoice.light);
      expect(controller.error, isNull);
    } finally {
      controller.dispose();
      mode.dispose();
      await directory.delete(recursive: true);
    }
  });
  test(
    'Typed task snapshots cannot mutate storage and commands persist',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'focustrack-tasks-',
      );
      final store = FocusTrackStore(directory);
      final today = dayKey(DateTime.now());
      try {
        await store.load();
        await store.addTask('Review');
        final snapshot = store.tasksForDay(today);
        expect(() => snapshot.clear(), throwsUnsupportedError);
        await store.setTaskDone(0, true);
        expect(snapshot.single.done, false);
        final loaded = FocusTrackStore(directory);
        await loaded.load();
        expect(loaded.tasksForDay(today).single.done, true);
        await loaded.removeTask(0);
        expect(loaded.tasksForDay(today), isEmpty);
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );

  test('Dashboard getters and Days navigation commands', () async {
    final directory = await Directory.systemTemp.createTemp(
      'focustrack-glance-',
    );
    final store = FocusTrackStore(directory);
    final controller = WorkspaceController(
      store,
      onMessage: (_) {},
      beforePrompt: () {},
      desktop: TestDesktop(),
    );
    try {
      await store.load();
      final now = DateTime.now();
      final today = dayKey(now);
      await store.addTask('Plan', now: now);
      await store.addTask('Ship', now: now);
      await store.setTaskDone(1, true, now: now);
      await store.log('Standup', at: now);
      final progress = controller.todayProgress;
      expect((progress.done, progress.total), (1, 2));
      expect(controller.notesOn(today), 1);
      expect(controller.lastSevenDays.last, today);
      expect(controller.lastSevenDays, hasLength(7));
      expect(controller.thisWeek, contains(today));
      expect(DateTime.parse(controller.thisWeek.first).weekday, 1);
      expect(controller.attentionDays, {today});
      await store.setInterval(60);
      expect(controller.checkInProgress, lessThan(.05));
      expect(controller.nextCheckIn, matches(RegExp(r'^\d\d:\d\d$')));

      // The heatmap follows the selected day and never pages past this month.
      final thisMonth = DateTime(now.year, now.month);
      expect(controller.shownMonth, thisMonth);
      expect(controller.canShowNextMonth, false);
      controller.shiftMonth(1);
      expect(controller.shownMonth, thisMonth);
      controller.shiftMonth(-1);
      expect(controller.shownMonth, DateTime(now.year, now.month - 1));
      expect(controller.canShowNextMonth, true);
      final earlier = dayKey(DateTime(now.year, now.month - 1, 15));
      controller.selectDay(earlier);
      expect(controller.selected, earlier);
      expect(controller.shownMonth, DateTime(now.year, now.month - 1));

      // Week strip: open the Days page on a day; the month follows it.
      controller.update(() => controller.error = 'old');
      controller.openDay(today);
      expect(controller.page, 1);
      expect(controller.selected, today);
      expect(controller.error, isNull);
      expect(controller.shownMonth, thisMonth);

      // Popup chip prefills the note with the caret at the end.
      controller.prefillNote('Plan');
      expect(controller.promptNote.text, 'Plan');
      expect(controller.promptNote.selection.baseOffset, 4);
    } finally {
      controller.dispose();
      await directory.delete(recursive: true);
    }
  });

  group('Start of day', () {
    late Directory directory;
    late FocusTrackStore store;
    late TestDesktop desktop;
    late WorkspaceController controller;
    final now = DateTime.now();
    final today = dayKey(now);
    final yesterday = dayKey(now.subtract(const Duration(days: 1)));

    Future<void> setUpDay(
      WidgetTester tester, {
      required String started,
    }) async {
      directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('focustrack-day-'),
      ))!;
      store = FocusTrackStore(directory);
      await tester.runAsync(store.load);
      store.data['startupInitialized'] = true;
      store.data['dayStartedOn'] = started;
      // Overdue: a plain reminder tick would open the popup.
      store.data['nextPrompt'] = now
          .subtract(const Duration(minutes: 5))
          .toIso8601String();
      store.data['taskDays'] = <String, dynamic>{
        yesterday: [
          {'text': 'Finished yesterday', 'done': true},
          {'text': 'Still open', 'done': false},
        ],
      };
      desktop = TestDesktop();
      controller = WorkspaceController(
        store,
        onMessage: (_) {},
        beforePrompt: () {},
        desktop: desktop,
      );
    }

    Future<void> tearDownDay(WidgetTester tester) async {
      controller.dispose();
      await tester.runAsync(() => directory.delete(recursive: true));
    }

    testWidgets('initialize on a new day opens the dashboard, not the popup', (
      tester,
    ) async {
      await setUpDay(tester, started: yesterday);
      controller.page = 2;
      controller.initialize();
      await tester.pump();
      await settle(tester, until: () => desktop.calls.contains('open'));
      expect(desktop.calls, ['open']);
      expect(controller.page, 0);
      expect(controller.selected, today);
      expect(store.dayStartedOn, today);
      expect(controller.todayTasks.single.text, 'Still open');
      expect(controller.todayTasks.single.carriedFrom, yesterday);
      await tearDownDay(tester);
    });

    testWidgets('initialize on an already-started day does not open', (
      tester,
    ) async {
      await setUpDay(tester, started: today);
      store.data['nextPrompt'] = now
          .add(const Duration(minutes: 30))
          .toIso8601String();
      controller.initialize();
      await tester.pump();
      await settle(tester);
      expect(desktop.calls, isEmpty);
      expect(controller.busy, false);
      // The stored (absent -> system) theme reaches the title bar at start.
      expect(desktop.themeCalls, ['system']);
      // Pending rollover still runs silently on a started day.
      expect(controller.todayTasks.single.text, 'Still open');
      await tearDownDay(tester);
    });

    testWidgets('overdue reminder on a new day opens the dashboard instead', (
      tester,
    ) async {
      await setUpDay(tester, started: yesterday);
      final before = DateTime.now();
      await drive(tester, controller.tick());
      expect(desktop.calls, ['open']);
      expect(controller.prompt, false);
      final next = store.nextPrompt.difference(before).inSeconds;
      expect(next, inInclusiveRange(60 * 60 - 1, 60 * 60 + 5));
      await drive(tester, controller.tick());
      expect(desktop.calls, ['open'], reason: 'once per day');
      // Normal reminders resume after the interval.
      store.data['nextPrompt'] = DateTime.now()
          .subtract(const Duration(seconds: 1))
          .toIso8601String();
      await drive(tester, controller.tick());
      expect(desktop.calls, ['open', 'prompt']);
      await tearDownDay(tester);
    });

    testWidgets('popup open or busy postpones start of day to a later tick', (
      tester,
    ) async {
      await setUpDay(tester, started: yesterday);
      controller.prompt = true;
      controller.error = 'Could not save. Your input is still here.';
      var wasBusy = false;
      controller.addListener(() => wasBusy |= controller.busy);
      await drive(tester, controller.tick());
      expect(desktop.calls, isEmpty);
      expect(store.dayStartedOn, yesterday);
      // Tasks still roll over (in the background) so the popup checklist
      // shows today's list; the popup's error and input stay untouched.
      expect(controller.todayTasks.single.text, 'Still open');
      expect(controller.error, 'Could not save. Your input is still here.');
      expect(wasBusy, false);
      controller.error = null;
      controller.prompt = false;
      controller.busy = true;
      await drive(tester, controller.tick());
      expect(desktop.calls, isEmpty);
      expect(store.dayStartedOn, yesterday);
      controller.busy = false;
      await drive(tester, controller.tick());
      expect(desktop.calls, ['open']);
      expect(store.dayStartedOn, today);
      await tearDownDay(tester);
    });

    testWidgets(
      'failing start of day still opens the dashboard once and keeps reminders',
      (tester) async {
        await setUpDay(tester, started: yesterday);
        final tmp = Directory('${store.path}.tmp');
        await tester.runAsync(tmp.create);
        final before = store.json;
        await drive(tester, controller.tick());
        // Dashboard opens once with the error visible; no popup on that tick.
        expect(desktop.calls, ['open']);
        expect(controller.page, 0);
        expect(controller.error, contains('Could not save'));
        expect(controller.busy, false);
        expect(store.json, before);
        // Still failing: the overdue reminder runs on the persisted deadline.
        await drive(tester, controller.tick());
        expect(desktop.calls, ['open', 'prompt']);
        expect(store.dayStartedOn, yesterday);
        controller.prompt = false;
        await tester.runAsync(tmp.delete);
        await drive(tester, controller.tick());
        expect(store.dayStartedOn, today);
        expect(controller.todayTasks.single.text, 'Still open');
        expect(desktop.calls, ['open', 'prompt'], reason: 'no second open');
        await tearDownDay(tester);
      },
    );

    testWidgets('start of day keeps a reviewed earlier day selected', (
      tester,
    ) async {
      await setUpDay(tester, started: yesterday);
      controller.selected = '2026-11-15';
      await drive(tester, controller.tick());
      expect(desktop.calls, ['open']);
      expect(controller.selected, '2026-11-15');
      await tearDownDay(tester);
    });

    testWidgets('task list changed between showing and acting is refused', (
      tester,
    ) async {
      // Shown before midnight: yesterday's list [A (done), B, C].
      await setUpDay(tester, started: yesterday);
      store.data['taskDays'] = <String, dynamic>{
        yesterday: [
          {'text': 'A', 'done': true},
          {'text': 'B', 'done': false},
          {'text': 'C', 'done': false},
        ],
      };
      final shown = store.tasksForDay(yesterday);
      // Midnight: start of day carries B and C into today as [B, C].
      await drive(tester, controller.tick());
      expect(controller.todayTasks.map((t) => t.text), ['B', 'C']);
      final before = store.json;
      // Delete confirmed for B (index 1 when shown): would hit C now.
      await drive(tester, controller.removeTask(yesterday, 1, shown[1]));
      expect(controller.error, TaskListChanged.message);
      // Popup / dashboard checkbox on the stale list.
      await drive(tester, controller.setTaskDone(yesterday, 2, shown[2], true));
      expect(store.json, before);
      // Same day, but the item at the index changed meanwhile.
      final today0 = controller.todayTasks;
      await tester.runAsync(() => store.removeTask(0));
      await drive(tester, controller.removeTask(today, 0, today0[0]));
      expect(controller.error, TaskListChanged.message);
      expect(controller.todayTasks.single.text, 'C');
      // The store refuses too, even if the controller check is bypassed.
      await tester.runAsync(
        () => expectLater(
          store.removeTask(0, expectedText: 'B'),
          throwsA(isA<TaskListChanged>()),
        ),
      );
      await drive(tester, controller.removeTask(today, 0, today0[1]));
      expect(controller.todayTasks, isEmpty);
      await tearDownDay(tester);
    });

    testWidgets("task commands edit only today's list", (tester) async {
      await setUpDay(tester, started: today);
      store.data['nextPrompt'] = now
          .add(const Duration(minutes: 30))
          .toIso8601String();
      await drive(tester, controller.startDayIfNeeded());
      controller.task.text = '  Plan sprint  ';
      await drive(tester, controller.addTask());
      expect(controller.task.text, isEmpty);
      expect(controller.todayTasks.map((t) => t.text), [
        'Still open',
        'Plan sprint',
      ]);
      var shown = controller.todayTasks;
      await drive(tester, controller.setTaskDone(today, 1, shown[1], true));
      expect(controller.todayTasks[1].done, true);
      shown = controller.todayTasks;
      await drive(tester, controller.removeTask(today, 0, shown[0]));
      expect(controller.todayTasks.single.text, 'Plan sprint');
      expect(store.tasksForDay(yesterday).single.text, 'Finished yesterday');
      expect(store.tasksForDay(yesterday).single.done, true);
      expect(desktop.calls, isEmpty);
      await tearDownDay(tester);
    });

    testWidgets('midnight moves the selected day only if it was today', (
      tester,
    ) async {
      await setUpDay(tester, started: today);
      store.data['nextPrompt'] = now
          .add(const Duration(minutes: 30))
          .toIso8601String();
      controller.lastDay = now.subtract(const Duration(days: 1));
      controller.selected = yesterday;
      await drive(tester, controller.tick());
      expect(controller.selected, today);
      expect(dayKey(controller.lastDay), today);
      // A reviewed earlier day stays selected across midnight.
      final earlier = dayKey(now.subtract(const Duration(days: 5)));
      controller.lastDay = now.subtract(const Duration(days: 1));
      controller.selected = earlier;
      await drive(tester, controller.tick());
      expect(controller.selected, earlier);
      expect(desktop.calls, isEmpty);
      await tearDownDay(tester);
    });

    testWidgets('first run enables start with Windows once and records it', (
      tester,
    ) async {
      await setUpDay(tester, started: today);
      store.data['startupInitialized'] = false;
      await drive(tester, controller.initializeStartup());
      expect(desktop.startupCalls, [true, true]);
      expect(store.startupInitialized, true);
      expect(controller.startup, true);
      // Later runs only refresh the existing registration.
      await drive(tester, controller.initializeStartup());
      expect(desktop.startupCalls, [true, true, true]);
      await tearDownDay(tester);
    });

    // A window minimized without the minimize command (Win+M) gets no
    // frames; here no frame is pumped at all. The native calls must still
    // happen, or the popup never shows and every later reminder is blocked.
    testWidgets('popup and tray open still reach Windows when frames pause', (
      tester,
    ) async {
      await setUpDay(tester, started: today);
      final events = <Future<void> Function(DesktopEvent)>[];
      final paused = _ListeningDesktop(desktop, events.add);
      controller.dispose();
      controller = WorkspaceController(
        store,
        onMessage: (_) {},
        beforePrompt: () {},
        desktop: paused,
      );
      controller.initialize();
      unawaited(controller.showPrompt());
      await tester.binding.delayed(const Duration(milliseconds: 400));
      expect(desktop.calls, contains('prompt'));
      expect(controller.prompt, true);
      desktop.calls.clear();
      unawaited(events.single(DesktopEvent.open));
      for (var i = 0; i < 20 && !desktop.calls.contains('open'); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.binding.delayed(const Duration(milliseconds: 400));
      }
      expect(desktop.calls, containsAllInOrder(['dismiss', 'open']));
      expect(controller.prompt, false);
      await tearDownDay(tester);
    });
  });
}

/// Forwards to [inner] but captures the native event handler.
class _ListeningDesktop extends WindowsDesktop {
  _ListeningDesktop(this.inner, this.capture);
  final TestDesktop inner;
  final void Function(Future<void> Function(DesktopEvent)) capture;
  @override
  void listen(Future<void> Function(DesktopEvent)? handler) {
    if (handler != null) capture(handler);
  }

  @override
  Future<void> openDashboard() => inner.openDashboard();
  @override
  Future<void> showPrompt() => inner.showPrompt();
  @override
  Future<void> dismiss() => inner.dismiss();
  @override
  Future<bool> startupEnabled() => inner.startupEnabled();
  @override
  Future<void> setStartup(bool enabled) => inner.setStartup(enabled);
}

class _ThemeFailingDesktop extends TestDesktop {
  @override
  Future<void> setTheme(String mode) async =>
      throw MissingPluginException('theme');
}
