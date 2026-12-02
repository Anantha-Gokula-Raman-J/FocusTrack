import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/app/app_theme.dart';
import 'package:focustrack/domain/day_stats.dart' show weekOf;
import 'package:focustrack/presentation/components.dart'
    show longDayLabel, monthLabel, shortDayLabel;
import 'package:focustrack/presentation/glance_widgets.dart'
    show CheckInRing, ProgressRing;
import 'package:focustrack/presentation/motion.dart' show ProgressBar, PulseDot;
import 'package:focustrack/presentation/preferences_view.dart' show OptionCard;
import 'package:focustrack/main.dart';
import 'package:focustrack/store.dart';

void main() {
  testWidgets(
    'Dashboard logs work, persists checked tasks and shows daily JSON',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('focustrack-ui-'),
      ))!;
      final store = FocusTrackStore(dir);
      store.data['startupInitialized'] = true;
      store.data['dayStartedOn'] = dayKey(DateTime.now());
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        native,
        (call) async => call.method == 'startupEnabled' ? true : null,
      );
      await tester.pumpWidget(FocusTrackApp(store: store));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('note-field')),
        'Reviewed sprint scope',
      );
      await tester.runAsync(() => tester.tap(find.text('Log')));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      expect(
        store.entries(dayKey(DateTime.now())).single['text'],
        'Reviewed sprint scope',
      );
      await tester.enterText(
        find.byKey(const ValueKey('task-field')),
        'Follow up with engineers',
      );
      await tester.runAsync(() => tester.tap(find.byTooltip('Add task')));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      await tester.runAsync(() => tester.tap(find.byType(Checkbox)));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      expect(store.tasksForDay(dayKey(DateTime.now())).single.done, true);
      expect(store.todos, isEmpty);
      expect(
        tester
            .widget<Text>(find.text('Follow up with engineers'))
            .style
            ?.decoration,
        TextDecoration.lineThrough,
      );
      await tester.tap(find.byTooltip('Days'));
      await tester.pumpAndSettle();
      // The Days page lists the selected day's tasks read-only.
      expect(find.text('Follow up with engineers'), findsOneWidget);
      expect(find.text('Tasks  (1 of 1 done)', findRichText: true), findsOne);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byTooltip('Remove task'), findsNothing);
      await tester.tap(find.text('View raw JSON'));
      await tester.pumpAndSettle();
      expect(find.textContaining('"activities"'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() => dir.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets('Compact popup validates empty input and skips without logging', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-prompt-'),
    ))!;
    final store = FocusTrackStore(dir);
    store.data['startupInitialized'] = true;
    final calls = <String>[];
    final today = dayKey(DateTime.now());
    final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    store.data['dayStartedOn'] = today;
    store.data['taskDays'] = <String, dynamic>{
      // Finished tasks stay on their day and never appear in today's popup.
      yesterday: [
        {'text': 'Yesterday finished', 'done': true},
      ],
      today: [
        {
          'text': 'Follow up on blocker',
          'done': false,
          'carriedFrom': yesterday,
        },
      ],
    };
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(native, (
      call,
    ) async {
      calls.add(call.method);
      return call.method == 'startupEnabled' ? true : null;
    });
    await tester.pumpWidget(FocusTrackApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preferences'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => tester.tap(find.text('30 min')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(store.intervalMinutes, 30);
    // Re-clicking the selected preset re-applies it and restarts the countdown.
    store.data['nextPrompt'] = DateTime.now()
        .add(const Duration(minutes: 2))
        .toIso8601String();
    await tester.runAsync(() => tester.tap(find.text('30 min')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(store.intervalMinutes, 30);
    expect(
      store.nextPrompt.difference(DateTime.now()).inMinutes,
      inInclusiveRange(28, 30),
    );
    await tester.enterText(find.byKey(const ValueKey('custom-interval')), '0');
    await tester.tap(find.text('Apply interval'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a value from 1 to 1440.'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('custom-interval')), '17');
    await tester.runAsync(() => tester.tap(find.text('Apply interval')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(store.intervalMinutes, 17);
    await tester.ensureVisible(find.text('Preview check-in'));
    await tester.tap(find.text('Preview check-in'));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(440, 330));
    await tester.pumpAndSettle();
    expect(calls, contains('prompt'));
    expect(find.text('What are you working on?'), findsOneWidget);
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(
      find.text('Add a few words about your current work.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Skip'));
    await tester.runAsync(() => tester.tap(find.text('Skip')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpAndSettle();
    expect(store.days, isEmpty);
    expect(calls, contains('dismiss'));
    expect(calls, isNot(contains('open')));
    // A tray click is the only event that requests the full native dashboard.
    tester.binding.channelBuffers.push(
      'focustrack/windows',
      const StandardMethodCodec().encodeMethodCall(const MethodCall('open')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(calls.last, 'open');
    tester.binding.channelBuffers.push(
      'focustrack/windows',
      const StandardMethodCodec().encodeMethodCall(const MethodCall('logNow')),
      (_) {},
    );
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(440, 330));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Resolved an engineering blocker',
    );
    await tester.runAsync(() => tester.tap(find.text('Log')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(find.text('Note saved'), findsOneWidget);
    expect(calls.last, 'prompt');
    expect(
      store.entries(dayKey(DateTime.now())).single['text'],
      'Resolved an engineering blocker',
    );
    final nextPrompt = store.nextPrompt;
    expect(
      nextPrompt.difference(DateTime.now()).inMinutes,
      inInclusiveRange(16, 17),
    );
    expect(find.text('Yesterday finished'), findsNothing);
    expect(find.text('from ${shortDayLabel(yesterday)}'), findsOneWidget);
    await tester.runAsync(() => tester.tap(find.byType(Checkbox)));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    expect(store.tasksForDay(today).single.done, true);
    expect(store.tasksForDay(yesterday).single.text, 'Yesterday finished');
    expect(
      tester.widget<Text>(find.text('Follow up on blocker')).style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Done'));
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpAndSettle();
    expect(store.nextPrompt, nextPrompt);
    expect(calls.last, 'dismiss');
    expect(calls.where((call) => call == 'open').length, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => dir.delete(recursive: true));
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
    'First launch on a new day opens the dashboard with carried tasks',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('focustrack-day-'),
      ))!;
      final store = FocusTrackStore(dir);
      final now = DateTime.now();
      final today = dayKey(now);
      final yesterday = dayKey(now.subtract(const Duration(days: 1)));
      store.data['startupInitialized'] = true;
      store.data['dayStartedOn'] = yesterday;
      // Overdue: without start of day this would open the popup.
      store.data['nextPrompt'] = now
          .subtract(const Duration(minutes: 5))
          .toIso8601String();
      store.data['taskDays'] = <String, dynamic>{
        yesterday: [
          {'text': 'Send status mail', 'done': true},
          {'text': 'Review PR 214', 'done': false},
        ],
      };
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(native, (
        call,
      ) async {
        calls.add(call.method);
        return call.method == 'startupEnabled' ? true : null;
      });
      await tester.pumpWidget(FocusTrackApp(store: store));
      for (var i = 0; i < 60 && !calls.contains('open'); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(calls, contains('open'));
      expect(calls, isNot(contains('prompt')));
      expect(store.dayStartedOn, today);
      expect(store.nextPrompt.isAfter(now), true);
      expect(store.tasksForDay(today).single.text, 'Review PR 214');
      expect(store.tasksForDay(today).single.carriedFrom, yesterday);
      expect(store.tasksForDay(yesterday).single.text, 'Send status mail');
      expect(find.text('Review PR 214'), findsOneWidget);
      expect(find.text('from ${shortDayLabel(yesterday)}'), findsOneWidget);
      expect(find.text('Send status mail'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() => dir.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets('Rich dashboard widgets navigate, prompt and prefill', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-rich-'),
    ))!;
    final store = FocusTrackStore(dir);
    final now = DateTime.now();
    final today = dayKey(now);
    final monday = weekOf(today).first;
    store.data['startupInitialized'] = true;
    store.data['dayStartedOn'] = today;
    store.data['intervalMinutes'] = 30;
    store.data['taskDays'] = <String, dynamic>{
      if (monday != today)
        monday: [
          {'text': 'Monday finished', 'done': true},
        ],
      today: [
        {
          'text': 'Draft the hiring plan',
          'done': false,
          'carriedFrom': '2026-11-01',
        },
        {'text': 'Review PR 214', 'done': false},
      ],
    };
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(native, (
      call,
    ) async {
      calls.add(call.method);
      return call.method == 'startupEnabled' ? true : null;
    });
    await tester.pumpWidget(FocusTrackApp(store: store));
    await tester.pumpAndSettle();

    // Carried tasks are grouped with their count; the glance ring counts.
    expect(find.text('Carried over (1)'), findsOneWidget);
    expect(find.text('Planned today'), findsOneWidget);
    expect(find.text('0 of 2 done'), findsOneWidget);

    // Week strip: a day of this week opens the Days page on that day.
    await tester.tap(find.byKey(ValueKey('week-$monday')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Previous month'), findsOneWidget);
    expect(find.text(longDayLabel(monday)), findsOneWidget);

    // Heatmap: it shows the opened day's month (Monday may be in the previous
    // month); page back, select a day there, then page forward to this month.
    final opened = DateTime.parse(monday);
    final month = DateTime(opened.year, opened.month);
    final previous = DateTime(opened.year, opened.month - 1);
    final current = DateTime(now.year, now.month);
    expect(find.text(monthLabel(month)), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text(monthLabel(previous)), findsOneWidget);
    final picked = dayKey(DateTime(previous.year, previous.month, 15));
    await tester.tap(find.byKey(ValueKey('heat-$picked')));
    await tester.pumpAndSettle();
    expect(find.text(longDayLabel(picked)), findsOneWidget);
    expect(find.text('No notes on this day.'), findsOneWidget);
    for (
      var i = 0;
      i < 2 && find.text(monthLabel(current)).evaluate().isEmpty;
      i++
    ) {
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
    }
    expect(find.text(monthLabel(current)), findsOneWidget);
    // The heatmap never pages past the current month.
    final next = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.chevron_right),
        matching: find.byType(IconButton),
      ),
    );
    expect(next.onPressed, isNull);

    // Glance check-in ring: tapping it is "Log now".
    await tester.tap(find.byTooltip('Today'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('glance-checkin')),
        matching: find.byType(CheckInRing),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls, contains('prompt'));
    expect(find.text('What are you working on?'), findsOneWidget);

    // Popup task chip prefills the note with the task text.
    await tester.binding.setSurfaceSize(const Size(460, 380));
    await tester.pumpAndSettle();
    expect(find.text('Working on…'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('task-chip-1')));
    await tester.tap(find.byKey(const ValueKey('task-chip-1')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Review PR 214',
    );
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => tester.tap(find.text('Skip')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpAndSettle();
    expect(store.days, isEmpty);

    // Preset card applies its interval.
    await tester.tap(find.byTooltip('Preferences'));
    await tester.pumpAndSettle();
    expect(find.text('about 10 check-ins in an 8-hour day'), findsOneWidget);
    await tester.runAsync(() => tester.tap(find.text('45 min')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();
    expect(store.intervalMinutes, 45);
    expect(
      store.nextPrompt.difference(DateTime.now()).inMinutes,
      inInclusiveRange(43, 45),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => dir.delete(recursive: true));
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('State animations stop when the platform disables animations', (
    tester,
  ) async {
    Widget host({required bool reduced, required double value}) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            const PulseDot(time: '10:00'),
            SizedBox(width: 100, child: ProgressBar(value: value)),
            ProgressRing(value: value, child: const SizedBox()),
          ],
        ),
      ),
    );
    await tester.pumpWidget(host(reduced: false, value: 0));
    await tester.pumpWidget(host(reduced: false, value: 1));
    expect(tester.hasRunningAnimations, true);
    // The pulse breathes a few times, then rests (pumpAndSettle finishes).
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, false);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host(reduced: true, value: 0));
    await tester.pumpWidget(host(reduced: true, value: 1));
    expect(tester.hasRunningAnimations, false);
  });

  // Found while rendering the demo: the filter outlived the search box, so
  // Days came back filtered under an empty field.
  testWidgets('Days search keeps its text and filter after leaving the page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-search-'),
    ))!;
    final store = FocusTrackStore(dir);
    final now = DateTime.now();
    final today = dayKey(now);
    store.data['startupInitialized'] = true;
    store.data['dayStartedOn'] = today;
    store.data['days'] = <String, dynamic>{
      today: [
        {
          'at': DateTime(now.year, now.month, now.day).toIso8601String(),
          'text': 'Reviewed the sprint board',
        },
        {
          'at': DateTime(now.year, now.month, now.day, 0, 1).toIso8601String(),
          'text': 'Answered support questions',
        },
      ],
    };
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      (call) async => call.method == 'startupEnabled' ? true : null,
    );
    await tester.pumpWidget(FocusTrackApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Days'));
    await tester.pumpAndSettle();
    final search = find.widgetWithText(TextField, 'Search this day’s notes');
    await tester.enterText(search, 'sprint');
    await tester.pumpAndSettle();
    expect(find.text('Answered support questions'), findsNothing);
    await tester.tap(find.byTooltip('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Days'));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller?.text, 'sprint');
    expect(find.text('Reviewed the sprint board'), findsOneWidget);
    expect(find.text('Answered support questions'), findsNothing);
    await tester.binding.setSurfaceSize(null);
    await tester.runAsync(() => dir.delete(recursive: true));
  });

  // Found in live Windows testing: a full-width snackbar covered the rail's
  // "Log now" button for several seconds after logging from the dashboard.
  for (final size in const [Size(1280, 900), Size(760, 600)]) {
    testWidgets('Confirmation snackbar never covers Log now at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('focustrack-snack-'),
      ))!;
      final store = FocusTrackStore(dir);
      store.data['startupInitialized'] = true;
      store.data['dayStartedOn'] = dayKey(DateTime.now());
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        native,
        (call) async => call.method == 'startupEnabled' ? true : null,
      );
      await tester.pumpWidget(FocusTrackApp(store: store));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('note-field')),
        'Checked the release plan',
      );
      await tester.ensureVisible(find.text('Log').last);
      await tester.runAsync(() => tester.tap(find.text('Log').last));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SnackBar), findsOneWidget);
      // The visible surface, not the SnackBar box (which includes margins).
      final snack = find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .first;
      final logNow = find.byTooltip('Log now').evaluate().isNotEmpty
          ? find.byTooltip('Log now').first
          : find.text('Log now').first;
      final overlap = tester.getRect(snack).intersect(tester.getRect(logNow));
      expect(
        overlap.width <= 0 || overlap.height <= 0,
        true,
        reason:
            'snackbar ${tester.getRect(snack)} overlaps Log now '
            '${tester.getRect(logNow)}',
      );
      await tester.pumpAndSettle(const Duration(seconds: 4));
      await tester.binding.setSurfaceSize(null);
    });
  }

  testWidgets(
    'Appearance cards switch the app theme; a failed write keeps it',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('focustrack-theme-ui-'),
      ))!;
      final store = FocusTrackStore(dir);
      store.data['startupInitialized'] = true;
      store.data['dayStartedOn'] = dayKey(DateTime.now());
      final themeCalls = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(native, (
        call,
      ) async {
        if (call.method == 'theme') themeCalls.add(call.arguments);
        return call.method == 'startupEnabled' ? true : null;
      });
      await tester.pumpWidget(FocusTrackApp(store: store));
      await tester.pumpAndSettle();
      ThemeMode mode() =>
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
      expect(mode(), ThemeMode.system);
      expect(themeCalls, ['system']);
      await tester.tap(find.byTooltip('Preferences'));
      await tester.pumpAndSettle();
      Finder card(String name) => find.byKey(ValueKey('theme-$name'));
      bool selected(String name) =>
          tester
              .widget<Semantics>(
                find
                    .descendant(
                      of: card(name),
                      matching: find.byType(Semantics),
                    )
                    .first,
              )
              .properties
              .selected ==
          true;
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Follows Windows'), findsOneWidget);
      expect(selected('system'), true);

      await tester.ensureVisible(card('dark'));
      await tester.pumpAndSettle();
      await tester.runAsync(() => tester.tap(card('dark')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
      expect(mode(), ThemeMode.dark);
      expect(
        Theme.of(tester.element(card('dark'))).brightness,
        Brightness.dark,
      );
      expect(store.themeMode.name, 'dark');
      expect(themeCalls, ['system', 'dark']);
      expect(find.text('Theme updated.'), findsOneWidget);
      expect(selected('dark'), true);
      expect(selected('system'), false);

      // A locked file keeps the old theme and the old selection.
      await tester.runAsync(() => Directory('${store.path}.tmp').create());
      await tester.runAsync(() => tester.tap(card('light')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
      expect(mode(), ThemeMode.dark);
      expect(selected('dark'), true);
      expect(find.textContaining('Could not save'), findsOneWidget);
      await tester.runAsync(() => Directory('${store.path}.tmp').delete());

      await tester.runAsync(() => tester.tap(card('light')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
      expect(mode(), ThemeMode.light);
      expect(
        Theme.of(tester.element(card('light'))).brightness,
        Brightness.light,
      );
      expect(themeCalls.last, 'light');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        native,
        null,
      );
      await tester.runAsync(() => dir.delete(recursive: true));
      await tester.binding.setSurfaceSize(null);
    },
  );

  // Review round 1 (S1, N3): the InkWell overlay sat under the opaque card
  // fill, so keyboard focus was invisible on unselected cards.
  for (final brightness in Brightness.values) {
    testWidgets('Option cards show focus, hover and disabled states '
        '(${brightness.name})', (tester) async {
      final p = brightness == Brightness.dark
          ? FocusPalette.dark
          : FocusPalette.light;
      Widget host({required bool selected, required bool enabled}) =>
          MaterialApp(
            theme: buildAppTheme(brightness),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 200,
                  child: OptionCard(
                    key: const ValueKey('card'),
                    selected: selected,
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark',
                    detail: 'Always dark',
                    onTap: enabled ? () {} : null,
                  ),
                ),
              ),
            ),
          );
      BoxDecoration box() =>
          tester
                  .widget<AnimatedContainer>(
                    find.byKey(const ValueKey('option-card-box')),
                  )
                  .decoration!
              as BoxDecoration;
      EdgeInsets padding() =>
          tester
                  .widget<AnimatedContainer>(
                    find.byKey(const ValueKey('option-card-box')),
                  )
                  .padding!
              as EdgeInsets;
      final ring = find.byKey(const ValueKey('option-card-focus-ring'));
      FocusNode node() => Focus.of(
        tester.element(find.byKey(const ValueKey('option-card-box'))),
      );
      double contrast(Color a, Color b) {
        final la = a.computeLuminance(), lb = b.computeLuminance();
        return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
      }

      for (final selected in [false, true]) {
        await tester.pumpWidget(host(selected: selected, enabled: true));
        await tester.pumpAndSettle();
        final rest = box().border!.top;
        expect(rest.width + padding().left, 15);
        expect(ring, findsNothing);
        node().requestFocus();
        await tester.pumpAndSettle();
        final focused = box().border!.top;
        expect(focused.width, greaterThan(rest.width), reason: '$selected');
        expect(focused.color, p.ink);
        // Content never shifts: border + padding stays 15px.
        expect(focused.width + padding().left, 15);
        expect(ring, findsOneWidget);
        final cardFill = Color.alphaBlend(box().color!, p.surface);
        expect(contrast(p.ink, cardFill), greaterThanOrEqualTo(3));
        expect(contrast(p.ink, p.paper), greaterThanOrEqualTo(3));
        node().unfocus();
        await tester.pumpAndSettle();
      }

      // Hover: a visible border and fill change on an unselected card.
      await tester.pumpWidget(host(selected: false, enabled: true));
      await tester.pumpAndSettle();
      final restFill = box().color;
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.byKey(const ValueKey('card'))));
      await tester.pumpAndSettle();
      expect(box().border!.top.color, p.muted);
      expect(box().color, isNot(restFill));
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();

      // Busy (onTap null): dimmed and reported as disabled.
      await tester.pumpWidget(host(selected: false, enabled: false));
      await tester.pumpAndSettle();
      final semantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byKey(const ValueKey('card')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(semantics.properties.enabled, false);
      expect(
        tester
            .widget<Opacity>(
              find
                  .descendant(
                    of: find.byKey(const ValueKey('card')),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        lessThan(1),
      );
    });
  }

  // Review round 1 (S2): a failed save on Preferences was shown only inside
  // "Your data", off-screen at 760x600.
  testWidgets('A failed theme save is announced inside the 760x600 viewport', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(760, 600));
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-theme-fail-'),
    ))!;
    final store = FocusTrackStore(dir);
    store.data['startupInitialized'] = true;
    store.data['dayStartedOn'] = dayKey(DateTime.now());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      (call) async => call.method == 'startupEnabled' ? true : null,
    );
    await tester.pumpWidget(FocusTrackApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Preferences'));
    await tester.pumpAndSettle();
    final dark = find.byKey(const ValueKey('theme-dark'));
    await tester.ensureVisible(dark);
    await tester.pumpAndSettle();
    await tester.runAsync(() => Directory('${store.path}.tmp').create());
    await tester.runAsync(() => tester.tap(dark));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final error = find.textContaining('Could not save');
    // Shown once, and actually on screen (hit-testable, inside the viewport).
    expect(error, findsOneWidget);
    expect(error.hitTestable(), findsOneWidget);
    final rect = tester.getRect(error);
    expect(
      const Rect.fromLTWH(0, 0, 760, 600).intersect(rect),
      rect,
      reason: '$rect',
    );
    expect(store.themeMode.name, 'system');
    await tester.runAsync(() => Directory('${store.path}.tmp').delete());
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      null,
    );
    await tester.runAsync(() => dir.delete(recursive: true));
    await tester.binding.setSurfaceSize(null);
  });

  // Review round 1 (N4): System default follows Windows' app mode live.
  testWidgets('System default follows the platform brightness live', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-theme-system-'),
    ))!;
    final store = FocusTrackStore(dir);
    store.data['startupInitialized'] = true;
    store.data['dayStartedOn'] = dayKey(DateTime.now());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      (call) async => call.method == 'startupEnabled' ? true : null,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(FocusTrackApp(store: store));
    await tester.pumpAndSettle();
    Brightness brightness() =>
        Theme.of(tester.element(find.byTooltip('Today').first)).brightness;
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect(brightness(), Brightness.light);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    expect(
      Theme.of(tester.element(find.byTooltip('Today').first))
          .extension<FocusPalette>()!
          .surface,
      FocusPalette.dark.surface,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    await tester.pumpWidget(const SizedBox());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      null,
    );
    await tester.runAsync(() => dir.delete(recursive: true));
    await tester.binding.setSurfaceSize(null);
  });
}
