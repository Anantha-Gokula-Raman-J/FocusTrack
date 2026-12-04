// Widget-level versions of the end-to-end journeys (integration_test/) for
// paths the other widget tests do not reach: delete confirmation, copy
// buttons with search, Pick a date, Preferences folder/startup, narrow
// layouts, recovery message, hover, the popup chip row and the timeline
// now marker.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/app/focustrack_app.dart';
import 'package:focustrack/data/activity_store.dart';
import 'package:focustrack/domain/date_labels.dart';
import 'package:focustrack/platform/windows_desktop.dart';
import 'package:focustrack/presentation/components.dart' show longDayLabel;

void main() {
  late Directory dir;
  late FocusTrackStore store;
  late List<MethodCall> calls;
  late List<String> clipboard;
  Object? startupFailure;
  final today = dayKey(DateTime.now());

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
    void Function(FocusTrackStore)? seed,
  }) async {
    await tester.binding.setSurfaceSize(size);
    dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-journey-'),
    ))!;
    store = FocusTrackStore(dir);
    store.data['startupInitialized'] = true;
    store.data['dayStartedOn'] = today;
    seed?.call(store);
    calls = [];
    clipboard = [];
    startupFailure = null;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(native, (call) async {
      calls.add(call);
      if (call.method == 'startupEnabled') return true;
      if (call.method == 'startup' && startupFailure != null) {
        throw startupFailure!;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    await tester.pumpWidget(FocusTrackApp(store: store));
    await tester.pumpAndSettle();
  }

  /// Taps [finder] and lets the resulting file write finish.
  Future<void> tapAndWrite(WidgetTester tester, Finder finder) async {
    await tester.runAsync(() => tester.tap(finder));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(native, null)
      ..setMockMethodCallHandler(SystemChannels.platform, null);
    await tester.runAsync(() => deleteWhenFree(dir));
    await tester.binding.setSurfaceSize(null);
    tester.platformDispatcher.clearAllTestValues();
  }

  Map<String, dynamic> entry(DateTime at, String text) => {
    'at': at.toIso8601String(),
    'text': text,
  };

  testWidgets('Dashboard delete asks first; hover highlights a row', (
    tester,
  ) async {
    await start(
      tester,
      seed: (s) => s.data['taskDays'] = <String, dynamic>{
        today: [
          {'text': 'Keep me', 'done': false},
          {'text': 'Remove me', 'done': false},
        ],
      },
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Keep me')));
    await tester.pumpAndSettle();
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    await mouse.removePointer();

    await tester.tap(find.byTooltip('Remove task').last);
    await tester.pumpAndSettle();
    expect(find.text('Remove this task?'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(store.tasksForDay(today), hasLength(2));
    await tester.tap(find.byTooltip('Remove task').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    // The dialog closes first; the write starts afterwards.
    await untilOnDisk(
      tester,
      store,
      (json) => json.contains('Keep me') && !json.contains('Remove me'),
    );
    expect(store.tasksForDay(today).single.text, 'Keep me');
    expect(find.text('Remove me'), findsNothing);
    await finish(tester);
  });

  testWidgets('Days copy the whole day while search filters the timeline', (
    tester,
  ) async {
    final now = DateTime.now();
    final early = DateTime(now.year, now.month, now.day);
    await start(
      tester,
      size: const Size(600, 900),
      seed: (s) => s.data['days'] = <String, dynamic>{
        today: [
          entry(early, 'Sprint planning'),
          entry(early.add(const Duration(seconds: 1)), 'Code review\nPR 214'),
        ],
      },
    );
    await tester.tap(find.byTooltip('Days'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField).last, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No notes match “zzz”.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'sprint');
    await tester.pumpAndSettle();
    expect(find.text('Code review\nPR 214'), findsNothing);
    for (final label in ['Copy with times', 'Copy as bullets', 'Copy JSON']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(clipboard, [
      store.dailyText(today),
      store.dailyBullets(today),
      store.dailyJson(today),
    ]);
    expect(clipboard[1], '• Sprint planning\n• Code review\n  PR 214');
    expect(find.text('Copied to clipboard.'), findsWidgets);

    // Pick a date: OK keeps the selected day.
    await tester.ensureVisible(find.text('Pick a date'));
    await tester.tap(find.text('Pick a date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text(longDayLabel(today)), findsWidgets);
    await finish(tester);
  });

  testWidgets('Preferences: folder, startup success and refusal, narrow', (
    tester,
  ) async {
    await start(tester, size: const Size(600, 1400));
    await tester.tap(find.byTooltip('Preferences'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Appearance now sits above "Your data" in the one-column layout.
    await tester.ensureVisible(find.text('Open data folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open data folder'));
    await tester.pump();
    expect(calls.last.method, 'folder');
    expect(calls.last.arguments, dir.path);

    final toggle = find.byType(Switch);
    expect(tester.widget<Switch>(toggle).value, true);
    await tapAndWrite(tester, toggle);
    expect(calls.last.method, 'startup');
    expect(calls.last.arguments, false);
    expect(tester.widget<Switch>(toggle).value, false);
    startupFailure = PlatformException(code: 'x', message: 'Refused');
    await tapAndWrite(tester, toggle);
    expect(find.textContaining('Refused'), findsOneWidget);
    expect(tester.widget<Switch>(toggle).value, false);
    await finish(tester);
  });

  testWidgets('Quick preset clicks show only the latest confirmation', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.byTooltip('Preferences'));
    await tester.pumpAndSettle();
    await tapAndWrite(tester, find.text('10 min'));
    await tapAndWrite(tester, find.text('30 min'));
    expect(store.intervalMinutes, 30);
    // Regression: messages queued, so the stale 10-minute one stayed up.
    expect(
      find.text('Check-ins updated. The next one is in 30 minutes.'),
      findsOneWidget,
    );
    expect(find.textContaining('in 10 minutes'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Recovered backup is announced; startup query failure too', (
    tester,
  ) async {
    await start(
      tester,
      seed: (s) => s.recoveryMessage = 'Recovered your previous backup.',
    );
    expect(find.text('Recovered your previous backup.'), findsOneWidget);
    await finish(tester);

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    final other = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-journey-'),
    ))!;
    final fresh = FocusTrackStore(other)
      ..data['dayStartedOn'] = today
      ..data['startupInitialized'] = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(native, (
      call,
    ) async {
      if (call.method == 'startupEnabled') {
        throw PlatformException(code: 'x', message: 'No registry');
      }
      return null;
    });
    await tester.pumpWidget(FocusTrackApp(store: fresh));
    await tester.pumpAndSettle();
    expect(find.textContaining('Startup could not be enabled'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      null,
    );
    await tester.runAsync(() => deleteWhenFree(other));
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('Popup chips show 2-3 tasks in one row at 460x380 and 125%', (
    tester,
  ) async {
    await start(
      tester,
      seed: (s) => s.data['taskDays'] = <String, dynamic>{
        today: [
          {
            'text': 'Prepare the quarterly review deck for leadership',
            'done': false,
          },
          {'text': 'Review PR 214', 'done': false},
          {'text': 'Update roadmap', 'done': false},
          {'text': 'Call the vendor about licences', 'done': false},
        ],
      },
    );
    await tester.tap(find.text('Log now'));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(460, 380));
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Regression: one 380px chip per line showed only the first task.
    final first = tester.getRect(find.byKey(const ValueKey('task-chip-0')));
    final second = tester.getRect(find.byKey(const ValueKey('task-chip-1')));
    expect(first.width, lessThanOrEqualTo(180));
    expect(second.top, first.top);
    expect(second.right, lessThanOrEqualTo(460));
    // The row scrolls sideways to the last chip; tapping it prefills.
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('task-chip-3')),
      find.byKey(const ValueKey('task-chips')),
      const Offset(-100, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-chip-3')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Call the vendor about licences',
    );
    expect(
      find.byTooltip(
        'Use as note: Prepare the quarterly review deck for '
        'leadership',
      ),
      findsOneWidget,
    );
    await tapAndWrite(tester, find.text('Skip'));
    await finish(tester);
  });

  testWidgets('Popup checklist with an empty list; Done closes', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Log now'));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(460, 380));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Answered support mail');
    await tapAndWrite(tester, find.text('Log'));
    expect(find.text('Nothing on today’s list.'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(calls.last.method, 'dismiss');
    await finish(tester);
  });

  testWidgets('Timeline now marker stays after a note timed later', (
    tester,
  ) async {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59);
    var later = now.add(const Duration(minutes: 30));
    if (later.isAfter(end)) later = end;
    await start(
      tester,
      seed: (s) => s.data['days'] = <String, dynamic>{
        today: [entry(later, 'Logged before the clock moved back')],
      },
    );
    final label = timeLabel(later.toIso8601String());
    // The note and the marker both show the note's time; marker below.
    expect(find.text(label), findsNWidgets(2));
    final rows = tester.widgetList<Text>(find.text(label)).length;
    expect(rows, 2);
    expect(
      tester.getTopLeft(find.text('now')).dy,
      greaterThan(tester.getTopLeft(find.text(label).first).dy),
    );
    expect(find.text('just now'), findsOneWidget);
    await finish(tester);
  });
}

/// Deletes [dir] once the last queued write has released its files (a
/// write may still be renaming when the test body ends).
Future<void> deleteWhenFree(Directory dir) async {
  for (var attempt = 1; ; attempt++) {
    try {
      await dir.delete(recursive: true);
      return;
    } on FileSystemException {
      if (attempt == 20) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}

/// Gives real time to file I/O started from the fake-async zone until the
/// saved file satisfies [done] (about 5 s of real time at most).
Future<void> untilOnDisk(
  WidgetTester tester,
  FocusTrackStore store,
  bool Function(String json) done,
) async {
  for (var i = 0; i < 250; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    final text = await tester.runAsync<String>(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final file = File(store.path);
      return await file.exists() ? await file.readAsString() : '';
    });
    if (done(text!)) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('The expected write never reached the disk.');
}
