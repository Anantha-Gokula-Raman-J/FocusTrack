// User scenarios for paths no other widget test reaches: Enter adds a task,
// picking an earlier day in Days, a failed checklist save (read-only data
// file), keyboard focus outlines, the minimum window sizes and launching
// through bootstrap() over a temporary APPDATA.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/app/app_theme.dart';
import 'package:focustrack/app/bootstrap.dart';
import 'package:focustrack/app/focustrack_app.dart';
import 'package:focustrack/data/activity_store.dart';
import 'package:focustrack/domain/date_labels.dart';
import 'package:focustrack/platform/windows_desktop.dart';
import 'package:focustrack/presentation/day_summary.dart';
import 'package:focustrack/presentation/components.dart'
    show longDayLabel, shortDayLabel;

import 'journeys_test.dart' show deleteWhenFree, untilOnDisk;

void main() {
  late Directory dir;
  late FocusTrackStore store;
  late List<MethodCall> calls;
  final today = dayKey(DateTime.now());

  void mockChannels(WidgetTester tester) {
    calls = [];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(native, (call) async {
      calls.add(call);
      if (call.method == 'startupEnabled') return true;
      return null;
    });
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
  }

  /// Creates a temp directory and registers cleanup that also runs when the
  /// test fails: surface size, text scale, channel mocks, and the directory
  /// (read-only cleared first). [finish] still waits for pending writes on
  /// the happy path.
  Future<Directory> tempRoot(WidgetTester tester, String prefix) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp(prefix),
    ))!;
    addTearDown(() async {
      tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(native, null)
        ..setMockMethodCallHandler(SystemChannels.platform, null);
      await tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearAllTestValues();
      if (!root.existsSync()) return;
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        await Process.run('attrib', ['-R', file.path]);
      }
      try {
        await deleteWhenFree(root);
      } on FileSystemException {
        // A write abandoned by a failed test may still hold a file; the OS
        // temp cleanup removes it later. The test already failed.
      }
    });
    return root;
  }

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
    void Function(FocusTrackStore)? seed,
  }) async {
    dir = await tempRoot(tester, 'focustrack-scenario-');
    await tester.binding.setSurfaceSize(size);
    store = FocusTrackStore(dir);
    store.data['startupInitialized'] = true;
    store.data['dayStartedOn'] = today;
    seed?.call(store);
    mockChannels(tester);
    await tester.pumpWidget(FocusTrackApp(store: store));
    await tester.pumpAndSettle();
  }

  /// Happy-path end: unmounts the app and deletes the data once its last
  /// write has released the files (the tear-down resets the rest).
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => deleteWhenFree(dir));
  }

  /// Taps [finder] and lets the resulting file write finish.
  Future<void> tapAndWrite(WidgetTester tester, Finder finder) async {
    await tester.runAsync(() => tester.tap(finder));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();
  }

  /// Sets or clears the Windows read-only attribute, like a user would in
  /// Explorer's file properties.
  Future<void> readOnly(WidgetTester tester, String path, bool on) async {
    final result = await tester.runAsync(
      () => Process.run('attrib', [on ? '+R' : '-R', path]),
    );
    expect(result!.exitCode, 0);
  }

  /// Presses Tab until the focused control sits inside a [T]; returns it.
  Future<T> tabTo<T extends Widget>(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final focused = FocusManager.instance.primaryFocus?.context;
      final widget = focused?.findAncestorWidgetOfExactType<T>();
      if (widget != null) return widget;
    }
    fail('Tab never reached a $T.');
  }

  Map<String, dynamic> entry(DateTime at, String text) => {
    'at': at.toIso8601String(),
    'text': text,
  };

  testWidgets('Enter in the task field adds the task and saves it', (
    tester,
  ) async {
    await start(tester);
    final field = find.byKey(const ValueKey('task-field'));
    await tester.tap(field);
    await tester.enterText(field, 'Send the invoice');
    await tester.runAsync(
      () => tester.testTextInput.receiveAction(TextInputAction.done),
    );
    await untilOnDisk(
      tester,
      store,
      (json) => json.contains('Send the invoice'),
    );
    expect(find.text('Send the invoice'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(store.tasksForDay(today).single.text, 'Send the invoice');
    await finish(tester);
  });

  testWidgets('Days: picking an earlier day in the list shows that day', (
    tester,
  ) async {
    final now = DateTime.now();
    final earlier = DateTime(now.year, now.month, now.day - 3, 10);
    final earlierKey = dayKey(earlier);
    await start(
      tester,
      seed: (s) => s.data['days'] = <String, dynamic>{
        earlierKey: [entry(earlier, 'Quarterly planning')],
        today: [entry(now, 'Inbox zero')],
      },
    );
    await tester.tap(find.byTooltip('Days'));
    await tester.pumpAndSettle();
    expect(find.text(longDayLabel(today)), findsOneWidget);
    expect(find.text('Quarterly planning'), findsNothing);

    await tester.tap(find.text(shortDayLabel(earlierKey)));
    await tester.pumpAndSettle();
    expect(find.text(longDayLabel(earlierKey)), findsOneWidget);
    expect(find.text('Quarterly planning'), findsOneWidget);
    expect(find.text('Inbox zero'), findsNothing);
    await finish(tester);
  });

  testWidgets('Checklist shows a failed save; clearing read-only retries', (
    tester,
  ) async {
    await start(
      tester,
      seed: (s) => s.data['taskDays'] = <String, dynamic>{
        today: [
          {'text': 'Review PR 214', 'done': false},
        ],
      },
    );
    await tester.tap(find.text('Log now'));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(460, 380));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Reviewed the PR');
    await tapAndWrite(tester, find.text('Log'));
    await untilOnDisk(tester, store, (json) => json.contains('Reviewed'));
    final task = find.widgetWithText(CheckboxListTile, 'Review PR 214');
    expect(task, findsOneWidget);

    await readOnly(tester, store.path, true);
    try {
      await tapAndWrite(tester, task);
      for (
        var i = 0;
        i < 100 && find.textContaining('Could not save').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('Could not save'), findsOneWidget);
      expect(tester.widget<CheckboxListTile>(task).value, false);
      expect(store.tasksForDay(today).single.done, false);
    } finally {
      await readOnly(tester, store.path, false);
    }

    await tapAndWrite(tester, task);
    await untilOnDisk(
      tester,
      store,
      (json) => json.contains(RegExp(r'"done":\s*true')),
    );
    expect(find.textContaining('Could not save'), findsNothing);
    expect(tester.widget<CheckboxListTile>(task).value, true);
    expect(store.tasksForDay(today).single.done, true);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await finish(tester);
  });

  testWidgets('Tab shows a focus outline on buttons and task checkboxes', (
    tester,
  ) async {
    await start(
      tester,
      seed: (s) => s.data['taskDays'] = <String, dynamic>{
        today: [
          {'text': 'Plan the sprint', 'done': false},
        ],
      },
    );
    final p = FocusPalette.light;

    final add = find.widgetWithText(FilledButton, 'Add');
    BorderSide? addOutline() =>
        (tester
                    .widget<Material>(
                      find
                          .descendant(of: add, matching: find.byType(Material))
                          .first,
                    )
                    .shape
                as OutlinedBorder?)
            ?.side;
    // The task checkbox outline is painted as a ring (outer minus inner
    // rounded rect); the ring's thickness is the border width.
    PaintPattern box(Color color, double width) =>
        paints..something((method, args) {
          if (method != #drawDRRect) return false;
          final outer = args[0] as RRect;
          final inner = args[1] as RRect;
          return (args[2] as Paint).color.toARGB32() == color.toARGB32() &&
              moreOrLessEquals(width).matches(inner.left - outer.left, {});
        });
    final checkbox = find.byType(Checkbox);
    expect(addOutline(), BorderSide.none);
    expect(tester.renderObject(checkbox), box(p.muted, 1.5));

    // Click into the task field, then Tab: the ink "Add" button gets a
    // marigold outline.
    await tester.tap(find.byKey(const ValueKey('task-field')));
    await tester.pumpAndSettle();
    await tabTo<FilledButton>(tester);
    expect(addOutline(), BorderSide(color: p.marigold, width: 2));

    // Keep tabbing: the task checkbox draws a heavier ink border and the
    // button's outline is gone.
    await tabTo<Checkbox>(tester);
    expect(tester.renderObject(checkbox), box(p.ink, 2.5));
    expect(addOutline(), BorderSide.none);

    // One more Tab moves on; the checkbox is quiet again.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(tester.renderObject(checkbox), box(p.muted, 1.5));
    await finish(tester);
  });

  // Minimum window 760x600 (flutter_window.cpp WM_GETMINMAXINFO; the client
  // area is about 16px narrower), the shell's narrow/wide switch at 960 and
  // the widths where Days and Preferences give the summary and theme cards
  // the least room (content 900 / 960 in the wide shell).
  for (final width in [744.0, 760.0, 959.0, 960.0, 1184.0, 1244.0]) {
    for (final scale in [1.0, 1.25]) {
      testWidgets('Days and Preferences fit at ${width}x600, text $scale', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await start(
          tester,
          size: Size(width, 600),
          seed: (s) => s.data['days'] = <String, dynamic>{
            today: [entry(DateTime.now(), 'Standup')],
          },
        );
        await tester.tap(find.byTooltip('Days'));
        await tester.pumpAndSettle();
        // No overflow; all three summary cards are inside the window.
        expect(tester.takeException(), isNull);
        final summary = find.byType(DaySummary);
        for (final title in ['Notes', 'Time span', 'Tasks']) {
          final card = find.descendant(of: summary, matching: find.text(title));
          expect(card, findsOneWidget);
          expect(tester.getRect(card).right, lessThanOrEqualTo(width));
        }

        await tester.tap(find.byTooltip('Preferences'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.byKey(const ValueKey('theme-dark')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final choice in ['light', 'dark', 'system']) {
          final card = find.byKey(ValueKey('theme-$choice'));
          expect(card, findsOneWidget);
          expect(tester.getRect(card).right, lessThanOrEqualTo(width));
        }
        await finish(tester);
      });
    }
  }

  testWidgets('Launch through bootstrap() over a temporary APPDATA', (
    tester,
  ) async {
    final appData = await tempRoot(tester, 'focustrack-appdata-');
    dir = appData;
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    mockChannels(tester);
    // Started on the test clock (runApp inside runAsync would mix real and
    // fake frame times); real time is given to the file I/O until it runs.
    var launched = false;
    unawaited(
      bootstrap({'APPDATA': appData.path}).then((_) => launched = true),
    );
    for (var i = 0; i < 250 && !launched; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(launched, true);
    await tester.pumpAndSettle();
    expect(find.byType(FocusTrackApp), findsOneWidget);
    expect(find.textContaining('Unable to load'), findsNothing);
    expect(find.text('Log now'), findsWidgets);
    // First launch creates %APPDATA%\FocusTrack and records that startup
    // was set up, without touching anything outside the temp profile.
    final saved = FocusTrackStore(Directory('${appData.path}\\FocusTrack'));
    await untilOnDisk(
      tester,
      saved,
      (json) => json.contains(RegExp(r'"startupInitialized":\s*true')),
    );
    await finish(tester);
  });
}
