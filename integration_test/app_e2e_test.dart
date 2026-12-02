// End-to-end journeys on the Windows desktop embedder.
//
// Each test drives the full app (loadApp -> FocusTrackApp -> Home) over a
// FocusTrack data root in a fresh temp directory (never %APPDATA%). The
// `focustrack/windows` channel is mocked, so no call reaches the native
// runner: no registry writes, no window moves, no folder windows. Outbound
// calls are recorded; inbound tray events are injected through the channel.
//
// Run: scripts/e2e.ps1 (or flutter test integration_test -d windows).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/app/bootstrap.dart';
import 'package:focustrack/app/focustrack_app.dart';
import 'package:focustrack/data/activity_store.dart';
import 'package:focustrack/domain/date_labels.dart';
import 'package:focustrack/domain/day_stats.dart' show shiftDay;
import 'package:focustrack/platform/windows_desktop.dart' show native;
import 'package:focustrack/presentation/components.dart'
    show longDayLabel, monthLabel, shortDayLabel;
import 'package:focustrack/presentation/glance_widgets.dart' show CheckInRing;
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.platformDispatcher.clearAllTestValues();
  });

  testWidgets('First launch on a new day opens the dashboard and plans it', (
    tester,
  ) async {
    final h = await Harness.start(tester, startupEnabled: false);
    final today = dayKey(DateTime.now());
    await pumpUntil(tester, () => h.methods.contains('open'));
    expect(h.methods, isNot(contains('prompt')));
    // First run enables start with Windows once (mocked: no registry write).
    expect(h.argsOf('startup'), [true]);
    expect(h.disk['dayStartedOn'], today);
    expect(h.disk['startupInitialized'], true);
    expect(find.text('Plan your day: add the first task.'), findsOneWidget);
    final reminder = h.disk['nextPrompt'] as String;

    // Add with the button, with Enter, and ignore whitespace.
    await typeInto(
      tester,
      find.byKey(const ValueKey('task-field')),
      '  Review sprint plan  ',
    );
    await tester.tap(find.text('Add'));
    await pumpUntil(tester, () => h.diskTasks(today).length == 1);
    await typeInto(
      tester,
      find.byKey(const ValueKey('task-field')),
      'Call the vendor',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await pumpUntil(tester, () => h.diskTasks(today).length == 2);
    await typeInto(tester, find.byKey(const ValueKey('task-field')), '   ');
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(h.diskTasks(today).map((t) => t['text']), [
      'Review sprint plan',
      'Call the vendor',
    ]);
    expect(find.text('0 of 2 done'), findsOneWidget);

    // Complete: persisted at once, struck through.
    await tester.tap(find.byType(Checkbox).first);
    await pumpUntil(tester, () => h.diskTasks(today).first['done'] == true);
    expect(
      tester.widget<Text>(find.text('Review sprint plan')).style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(find.text('1 of 2 done'), findsOneWidget);

    // Delete needs confirmation: Keep leaves it, Remove deletes it.
    await tester.tap(find.byTooltip('Remove task').last);
    await tester.pumpAndSettle();
    expect(find.text('Remove this task?'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(h.diskTasks(today).length, 2);
    await tester.tap(find.byTooltip('Remove task').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await pumpUntil(tester, () => h.diskTasks(today).length == 1);
    expect(find.text('Call the vendor'), findsNothing);

    // Dashboard log saves the note without moving the reminder.
    await typeInto(
      tester,
      find.byKey(const ValueKey('note-field')),
      'Reviewed sprint scope',
    );
    await tester.tap(find.text('Log'));
    await pumpUntil(
      tester,
      () =>
          h.diskNotes(today).length == 1 &&
          find.text('Activity saved to your day.').evaluate().isNotEmpty,
    );
    expect(h.diskNotes(today).single['text'], 'Reviewed sprint scope');
    expect(h.disk['nextPrompt'], reminder);
    expect(find.text('Reviewed sprint scope'), findsOneWidget);
    expect(h.methods.where((m) => m == 'open').length, 1);
    expect(h.methods, isNot(contains('prompt')));
    await h.close(tester);
  });

  testWidgets('Carried tasks from earlier days and legacy todos roll over', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = dayKey(now);
    final d1 = shiftDay(today, -1), d3 = shiftDay(today, -3);
    final d5 = shiftDay(today, -5);
    final h = await Harness.start(
      tester,
      seed: seedData(
        dayStartedOn: d1,
        // Overdue since yesterday: a new day opens the dashboard instead.
        nextPrompt: now.subtract(const Duration(hours: 14)),
        todos: [
          {'text': 'Legacy item', 'done': false},
        ],
        taskDays: {
          d3: [
            {'text': 'Old unfinished', 'done': false},
            {'text': 'Old finished', 'done': true},
          ],
          d1: [
            {'text': 'Carried twice', 'done': false, 'carriedFrom': d5},
          ],
        },
      ),
    );
    await pumpUntil(tester, () => h.disk['dayStartedOn'] == today);
    await pumpUntil(tester, () => h.methods.contains('open'));
    expect(h.methods, isNot(contains('prompt')));
    final tasks = h.diskTasks(today);
    expect(tasks.map((t) => t['text']).toSet(), {
      'Legacy item',
      'Old unfinished',
      'Carried twice',
    });
    String? origin(String text) =>
        tasks.firstWhere((t) => t['text'] == text)['carriedFrom'] as String?;
    expect(origin('Old unfinished'), d3);
    expect(origin('Carried twice'), d5); // first origin kept
    expect(origin('Legacy item'), isNull);
    expect(h.disk['todos'], isEmpty);
    expect(h.diskTasks(d3).single['text'], 'Old finished');
    expect(h.disk.containsKey('taskDays') && h.taskDays.containsKey(d1), false);
    final next = DateTime.parse(h.disk['nextPrompt'] as String);
    expect(next.difference(DateTime.now()).inMinutes, inInclusiveRange(58, 60));

    // UI: carried group with origin chips, then the legacy item.
    expect(find.text('Carried over (2)'), findsOneWidget);
    expect(find.text('Planned today'), findsOneWidget);
    expect(find.text('from ${shortDayLabel(d3)}'), findsOneWidget);
    expect(find.text('from ${shortDayLabel(d5)}'), findsOneWidget);
    expect(find.text('Old finished'), findsNothing);
    await h.close(tester);
  });

  testWidgets('Daymark data migrates without touching the original', (
    tester,
  ) async {
    final today = dayKey(DateTime.now());
    final legacy = seedData(
      dayStartedOn: today,
      days: {
        today: [
          {'at': DateTime.now().toIso8601String(), 'text': 'Daymark note'},
        ],
      },
    );
    final h = await Harness.start(tester, legacy: legacy);
    expect(h.diskNotes(today).single['text'], 'Daymark note');
    expect(find.text('Daymark note'), findsOneWidget);
    expect(
      jsonDecode(File(h.legacyPath).readAsStringSync()),
      jsonDecode(jsonEncode(legacy)),
    );
    await h.close(tester);
  });

  testWidgets(
    'Overdue check-in: popup validates, logs, completes and closes with Done',
    (tester) async {
      final today = dayKey(DateTime.now());
      final h = await Harness.start(
        tester,
        seed: seedData(
          dayStartedOn: today,
          nextPrompt: DateTime.now().subtract(const Duration(minutes: 1)),
          taskDays: {
            today: [
              {'text': 'Prepare one-to-one notes for Priya', 'done': false},
              {'text': 'Review the hiring plan with recruiting', 'done': false},
              {'text': 'Update roadmap', 'done': false},
            ],
          },
        ),
      );
      // The real 10-second timer raises the overdue check-in.
      await pumpUntil(
        tester,
        () => h.methods.contains('prompt'),
        timeout: const Duration(seconds: 25),
      );
      expect(h.methods, isNot(contains('open')));
      await tester.binding.setSurfaceSize(const Size(460, 380));
      await tester.pumpAndSettle();
      expect(find.text('What are you working on?'), findsOneWidget);
      expectChipsVisible(tester, 460, count: 2);

      await tester.tap(find.text('Log'));
      await tester.pumpAndSettle();
      expect(
        find.text('Add a few words about your current work.'),
        findsOneWidget,
      );
      expect(h.diskNotes(today), isEmpty);

      // A chip prefills the note; the user can edit it before logging.
      await tester.tap(find.byKey(const ValueKey('task-chip-1')));
      await tester.pumpAndSettle();
      expect(
        promptField(tester).controller!.text,
        'Review the hiring plan with recruiting',
      );
      await typeInto(
        tester,
        find.byType(TextField),
        'Reviewed the hiring plan with recruiting',
      );
      await tester.tap(find.text('Log'));
      await pumpUntil(tester, () => h.diskNotes(today).length == 1);
      await pumpUntil(
        tester,
        () => find.text('Note saved').evaluate().isNotEmpty,
      );
      expect(
        h.diskNotes(today).single['text'],
        'Reviewed the hiring plan with recruiting',
      );
      final next = DateTime.parse(h.disk['nextPrompt'] as String);
      expect(
        next.difference(DateTime.now()).inMinutes,
        inInclusiveRange(58, 60),
      );

      // Checklist: complete a task, then Done closes without a second log.
      expect(find.text('0 of 3 done'), findsOneWidget);
      await tester.tap(find.byType(Checkbox).at(1));
      await pumpUntil(tester, () => h.diskTasks(today)[1]['done'] == true);
      expect(find.text('1 of 3 done'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await pumpUntil(tester, () => h.methods.last == 'dismiss');
      await tester.binding.setSurfaceSize(null);
      await tester.pumpAndSettle();
      expect(h.diskNotes(today).length, 1);
      expect(h.disk['nextPrompt'], next.toIso8601String());
      expect(find.byKey(const ValueKey('note-field')), findsOneWidget);
      await h.close(tester);
    },
  );

  testWidgets('Skip, tray events and the glance ring', (tester) async {
    final today = dayKey(DateTime.now());
    final h = await Harness.start(
      tester,
      seed: seedData(dayStartedOn: today, intervalMinutes: 30),
    );
    final before = h.disk['nextPrompt'];

    // Tray Log now -> popup; Skip schedules the next check-in, no note.
    h.emit(tester, 'logNow');
    await pumpUntil(tester, () => h.methods.contains('prompt'));
    expect(find.text('What are you working on?'), findsOneWidget);
    await typeInto(tester, find.byType(TextField), 'draft never logged');
    await tester.tap(find.text('Skip'));
    await pumpUntil(tester, () => h.methods.last == 'dismiss');
    expect(h.diskNotes(today), isEmpty);
    expect(h.disk['nextPrompt'], isNot(before));
    final next = DateTime.parse(h.disk['nextPrompt'] as String);
    expect(next.difference(DateTime.now()).inMinutes, inInclusiveRange(28, 30));

    // Native close of the popup ("skip") behaves like Skip; draft cleared.
    h.emit(tester, 'logNow');
    await pumpUntil(tester, () => h.count('prompt') == 2);
    expect(promptField(tester).controller!.text, isEmpty);
    h.emit(tester, 'skip');
    await pumpUntil(tester, () => h.count('dismiss') == 2);
    expect(h.diskNotes(today), isEmpty);

    // Tray Open while the popup shows: dismiss first, then the dashboard.
    h.emit(tester, 'logNow');
    await pumpUntil(tester, () => h.count('prompt') == 3);
    h.emit(tester, 'open');
    await pumpUntil(tester, () => h.methods.last == 'open');
    expect(h.methods.sublist(h.methods.length - 2), ['dismiss', 'open']);
    expect(find.byKey(const ValueKey('note-field')), findsOneWidget);

    // Glance check-in ring = Log now.
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('glance-checkin')),
        matching: find.byType(CheckInRing),
      ),
    );
    await pumpUntil(tester, () => h.count('prompt') == 4);
    expect(find.text('What are you working on?'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await pumpUntil(tester, () => h.count('dismiss') == 4);

    // Tray Quit asks the runner to exit (mocked: the test process stays).
    h.emit(tester, 'quit');
    await pumpUntil(tester, () => h.methods.contains('quit'));
    expect(h.diskNotes(today), isEmpty);
    await h.close(tester);
  });

  testWidgets('Days: week strip, heatmap, copy buttons, search, pick a date', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = dayKey(now);
    final earlier = shiftDay(today, -40);
    final empty = shiftDay(today, -41);
    final h = await Harness.start(
      tester,
      seed: seedData(
        dayStartedOn: today,
        days: {
          today: [
            note(minutesAgo(now, 90), 'Sprint planning with the team'),
            note(minutesAgo(now, 30), 'Reviewed PR 214\nLeft two comments'),
          ],
          earlier: [note(DateTime.parse('${earlier}T10:15:00'), 'Old note')],
        },
      ),
    );
    final saved = await Clipboard.getData(Clipboard.kTextPlain);
    try {
      // Week strip: today's tile opens Days on today.
      await tester.tap(find.byKey(ValueKey('week-$today')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Previous month'), findsOneWidget);
      expect(find.text(longDayLabel(today)), findsWidgets);

      // Search narrows the timeline only; exports keep the whole day.
      await typeInto(tester, find.byType(TextField).last, 'sprint');
      await tester.pumpAndSettle();
      expect(find.text('Sprint planning with the team'), findsOneWidget);
      expect(find.text('Reviewed PR 214\nLeft two comments'), findsNothing);
      await tester.tap(find.text('Copy with times'));
      await pumpUntil(
        tester,
        () => find.text('Copied to clipboard.').evaluate().isNotEmpty,
      );
      final text = await clipboardText();
      expect(text, contains('Sprint planning with the team'));
      expect(text, contains('Reviewed PR 214'));
      expect(text, contains(timeLabel(minutesAgo(now, 30).toIso8601String())));
      await tester.tap(find.text('Copy as bullets'));
      await tester.pumpAndSettle();
      final bullets = await clipboardText();
      expect(bullets, startsWith('• Sprint planning with the team'));
      expect(bullets, contains('• Reviewed PR 214\n  Left two comments'));
      await tester.tap(find.text('Copy JSON'));
      await tester.pumpAndSettle();
      final json = jsonDecode(await clipboardText()) as Map<String, dynamic>;
      expect(json['activities'], hasLength(2));

      // Heatmap: page to the earlier month and open the noted day.
      final target = DateTime.parse(earlier);
      for (
        var i = 0;
        i < 3 &&
            find
                .text(monthLabel(DateTime(target.year, target.month)))
                .evaluate()
                .isEmpty;
        i++
      ) {
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(ValueKey('heat-$earlier')));
      await tester.pumpAndSettle();
      expect(find.text(longDayLabel(earlier)), findsWidgets);
      await typeInto(tester, find.byType(TextField).last, '');
      await tester.pumpAndSettle();
      expect(find.text('Old note'), findsOneWidget);

      // An empty day: text and bullet exports are disabled, JSON is not.
      await tester.tap(find.byKey(ValueKey('heat-$empty')));
      await tester.pumpAndSettle();
      expect(find.text('No notes on this day.'), findsOneWidget);
      expect(buttonEnabled(tester, 'Copy with times'), false);
      expect(buttonEnabled(tester, 'Copy as bullets'), false);
      expect(buttonEnabled(tester, 'Copy JSON'), true);

      // Pick a date (input mode, en-US) selects that day.
      await tester.ensureVisible(find.text('Pick a date'));
      await tester.tap(find.text('Pick a date'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      await typeInto(
        tester,
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextField),
        ),
        '${target.month.toString().padLeft(2, '0')}/'
        '${target.day.toString().padLeft(2, '0')}/${target.year}',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text(longDayLabel(earlier)), findsWidgets);
      expect(find.text('Old note'), findsOneWidget);
    } finally {
      await Clipboard.setData(ClipboardData(text: saved?.text ?? ''));
    }
    await h.close(tester);
  });

  testWidgets('Preferences: presets, custom interval, startup, data folder', (
    tester,
  ) async {
    final today = dayKey(DateTime.now());
    final h = await Harness.start(tester, seed: seedData(dayStartedOn: today));
    await tester.tap(find.byTooltip('Preferences'));
    await tester.pumpAndSettle();

    for (final minutes in [10, 30, 45, 60]) {
      await tester.tap(find.text(minutes == 60 ? '1 hour' : '$minutes min'));
      await pumpUntil(tester, () => h.disk['intervalMinutes'] == minutes);
      expect(find.textContaining('Every $minutes minutes'), findsWidgets);
    }

    // Invalid custom values never touch the file.
    final stamp = h.file.lastModifiedSync();
    // The field accepts digits only ("2.5" or "-5" cannot be typed).
    for (final bad in ['0', '1441', '']) {
      await typeInto(
        tester,
        find.byKey(const ValueKey('custom-interval')),
        bad,
      );
      await tester.tap(find.text('Apply interval'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a value from 1 to 1440.'), findsOneWidget);
    }
    expect(h.disk['intervalMinutes'], 60);
    expect(h.file.lastModifiedSync(), stamp);
    await typeInto(tester, find.byKey(const ValueKey('custom-interval')), '90');
    await tester.tap(find.text('Apply interval'));
    await pumpUntil(
      tester,
      () =>
          h.disk['intervalMinutes'] == 90 &&
          find
              .text('Check-ins updated. The next one is in 90 minutes.')
              .evaluate()
              .isNotEmpty,
    );
    expect(find.text('Enter a value from 1 to 1440.'), findsNothing);

    // Startup switch: success turns it off; a refused write keeps it off.
    final toggle = find.byType(Switch);
    await tester.ensureVisible(toggle);
    expect(tester.widget<Switch>(toggle).value, true);
    await tester.tap(toggle);
    await pumpUntil(tester, () => h.argsOf('startup').contains(false));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, false);
    h.startupFailure = PlatformException(
      code: 'startup',
      message: 'Registry write refused',
    );
    await tester.tap(toggle);
    await pumpUntil(
      tester,
      () => find.textContaining('Could not save').evaluate().isNotEmpty,
    );
    expect(find.textContaining('Registry write refused'), findsOneWidget);
    expect(tester.widget<Switch>(toggle).value, false);
    expect(h.startupEnabled, false);

    // Open data folder asks the runner for the data directory.
    await tester.ensureVisible(find.text('Open data folder'));
    await tester.tap(find.text('Open data folder'));
    await pumpUntil(tester, () => h.methods.contains('folder'));
    expect(h.argsOf('folder').single, h.store.directory.path);
    expect(find.text(h.store.path), findsOneWidget);

    // Preview check-in opens the popup.
    await tester.ensureVisible(find.text('Preview check-in'));
    await tester.tap(find.text('Preview check-in'));
    await pumpUntil(tester, () => h.methods.contains('prompt'));
    expect(find.text('What are you working on?'), findsOneWidget);
    await h.close(tester);
  });

  testWidgets('Appearance: Dark is saved, applied and kept after a restart', (
    tester,
  ) async {
    final today = dayKey(DateTime.now());
    final h = await Harness.start(tester, seed: seedData(dayStartedOn: today));
    ThemeMode mode() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;
    // No themeMode key yet: System default, sent to the runner at start.
    expect(h.disk.containsKey('themeMode'), false);
    expect(mode(), ThemeMode.system);
    expect(h.argsOf('theme'), ['system']);

    await tester.tap(find.byTooltip('Preferences'));
    await tester.pumpAndSettle();
    final dark = find.byKey(const ValueKey('theme-dark'));
    await tester.ensureVisible(dark);
    await tester.pumpAndSettle();
    await tester.tap(dark);
    await pumpUntil(tester, () => h.disk['themeMode'] == 'dark');
    expect(h.disk['version'], 1);
    expect(mode(), ThemeMode.dark);
    expect(brightness(), Brightness.dark);
    expect(h.argsOf('theme').last, 'dark');
    expect(find.text('Theme updated.'), findsOneWidget);

    // Restart over the same data root: Dark is loaded and re-sent.
    await tester.pumpWidget(const SizedBox());
    h.calls.clear();
    final reloaded = await loadApp(h.root);
    expect(reloaded.failure, isNull);
    await tester.pumpWidget(reloaded);
    await tester.pumpAndSettle();
    expect(mode(), ThemeMode.dark);
    expect(brightness(), Brightness.dark);
    expect(h.argsOf('theme'), ['dark']);
    await h.close(tester);
  });

  testWidgets(
    'A failed write keeps the note and shows the error; retry works',
    (tester) async {
      final today = dayKey(DateTime.now());
      final h = await Harness.start(
        tester,
        seed: seedData(dayStartedOn: today),
      );
      final original = h.file.readAsStringSync();

      // Dashboard: the data file is read-only, so the save fails.
      h.setReadOnly(true);
      await typeInto(
        tester,
        find.byKey(const ValueKey('note-field')),
        'Wrote the incident summary',
      );
      await tester.tap(find.text('Log'));
      await pumpUntil(
        tester,
        () => find.textContaining('Could not save').evaluate().isNotEmpty,
      );
      expect(h.file.readAsStringSync(), original);
      expect(h.store.activitiesForDay(today), isEmpty); // rolled back
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('note-field')))
            .controller!
            .text,
        'Wrote the incident summary',
      );
      h.setReadOnly(false);
      await tester.tap(find.text('Log'));
      await pumpUntil(tester, () => h.diskNotes(today).length == 1);
      expect(find.textContaining('Could not save'), findsNothing);

      // Popup: a failed log never enters the checklist; retry does.
      h.emit(tester, 'logNow');
      await pumpUntil(tester, () => h.methods.contains('prompt'));
      final deadline = h.disk['nextPrompt'];
      h.setReadOnly(true);
      await typeInto(
        tester,
        find.byType(TextField),
        'Paired on the flaky test',
      );
      await tester.tap(find.text('Log'));
      await pumpUntil(
        tester,
        () => find.textContaining('Could not save').evaluate().isNotEmpty,
      );
      expect(find.text('Note saved'), findsNothing);
      expect(promptField(tester).controller!.text, 'Paired on the flaky test');
      expect(h.store.data['nextPrompt'], deadline); // deadline rolled back
      h.setReadOnly(false);
      await tester.tap(find.text('Log'));
      await pumpUntil(
        tester,
        () => find.text('Note saved').evaluate().isNotEmpty,
      );
      expect(h.diskNotes(today).last['text'], 'Paired on the flaky test');
      await tester.tap(find.text('Done'));
      await pumpUntil(tester, () => h.methods.last == 'dismiss');
      await h.close(tester);
    },
  );

  testWidgets('A damaged file shows the fatal page and keeps the file', (
    tester,
  ) async {
    final h = await Harness.start(tester, raw: '{"version": 1, "days": [');
    expect(find.text('Your data didn’t open'), findsOneWidget);
    expect(find.textContaining('Unable to load your data.'), findsOneWidget);
    expect(h.file.readAsStringSync(), '{"version": 1, "days": [');
    expect(
      h.store.directory.listSync().where((f) => f.path.contains('.damaged-')),
      hasLength(1),
    );
    await tester.tap(find.text('Open data folder'));
    await pumpUntil(tester, () => h.methods.contains('folder'));
    expect(h.argsOf('folder').single, h.store.directory.path);
    expect(h.methods, isNot(contains('open')));
    await h.close(tester);
  });

  testWidgets('A damaged file with a backup recovers and says so', (
    tester,
  ) async {
    final today = dayKey(DateTime.now());
    final backup = seedData(
      dayStartedOn: today,
      days: {
        today: [note(DateTime.now(), 'From the backup')],
      },
    );
    final h = await Harness.start(
      tester,
      raw: 'not json',
      backup: jsonEncode(backup),
      settle: false,
    );
    await pumpUntil(
      tester,
      () => find
          .textContaining('Recovered your previous backup')
          .evaluate()
          .isNotEmpty,
    );
    expect(find.text('From the backup'), findsOneWidget);
    expect(
      h.store.directory.listSync().where((f) => f.path.contains('.damaged-')),
      hasLength(1),
    );
    await h.close(tester);
  });

  testWidgets('Timeline keeps the now marker after a note timed later', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = dayKey(now);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59);
    var later = now.add(const Duration(minutes: 30));
    if (later.isAfter(endOfDay)) later = endOfDay;
    final h = await Harness.start(
      tester,
      seed: seedData(
        dayStartedOn: today,
        days: {
          today: [note(later, 'Logged before the clock moved back')],
        },
      ),
    );
    final label = timeLabel(later.toIso8601String());
    final noteTop = tester.getTopLeft(find.text(label).first).dy;
    final nowTop = tester.getTopLeft(find.text('now')).dy;
    expect(nowTop, greaterThan(noteTop));
    // The marker shows the note's time, never an earlier one.
    expect(find.text(label), findsNWidgets(2));
    expect(find.text('just now'), findsOneWidget);
    await h.close(tester);
  });

  testWidgets('Narrow 760x600 and 125% text keep every page usable', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = dayKey(now);
    final h = await Harness.start(
      tester,
      seed: seedData(
        dayStartedOn: today,
        days: {
          today: [
            note(minutesAgo(now, 200), 'Planned priorities for the week'),
            note(minutesAgo(now, 20), 'Reviewed implementation options'),
          ],
        },
        taskDays: {
          today: [
            {
              'text': 'Review the next sprint plan with the team',
              'done': false,
            },
            {'text': 'Draft the Q1 hiring plan', 'done': false},
            {'text': 'Follow up on blockers', 'done': true},
          ],
        },
      ),
    );
    await tester.binding.setSurfaceSize(const Size(760, 600));
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Draft the Q1 hiring plan'), findsOneWidget);
    for (final page in ['Days', 'Preferences', 'Today']) {
      await tester.tap(find.byTooltip(page));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: page);
    }
    h.emit(tester, 'logNow');
    await pumpUntil(tester, () => h.methods.contains('prompt'));
    await tester.binding.setSurfaceSize(const Size(460, 380));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expectChipsVisible(tester, 460, count: 2);
    // Footer pinned and inside the window.
    expect(tester.getBottomLeft(find.text('Skip')).dy, lessThanOrEqualTo(380));
    await tester.tap(find.text('Skip'));
    await pumpUntil(tester, () => h.methods.last == 'dismiss');
    await tester.binding.setSurfaceSize(null);
    await h.close(tester);
  });
}

/// One FocusTrack data root in a fresh temp directory with a mocked
/// `focustrack/windows` channel.
class Harness {
  Harness._(this.root, this.app);
  final Directory root;
  final FocusTrackApp app;
  final calls = <MethodCall>[];
  bool startupEnabled = true;
  Object? startupFailure;

  FocusTrackStore get store => app.store;
  File get file => File(store.path);
  String get legacyPath => '${root.path}\\Daymark\\daymark.json';
  Map<String, dynamic> get disk =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  Map<String, dynamic> get taskDays =>
      disk['taskDays'] as Map<String, dynamic>? ?? const {};
  List<dynamic> diskTasks(String day) =>
      file.existsSync() ? taskDays[day] as List<dynamic>? ?? const [] : [];
  List<dynamic> diskNotes(String day) => file.existsSync()
      ? (disk['days'] as Map<String, dynamic>)[day] as List<dynamic>? ??
            const []
      : const [];
  List<String> get methods => [for (final call in calls) call.method];
  int count(String method) => methods.where((m) => m == method).length;
  List<Object?> argsOf(String method) => [
    for (final call in calls)
      if (call.method == method) call.arguments,
  ];

  static Future<Harness> start(
    WidgetTester tester, {
    Map<String, dynamic>? seed,
    String? raw,
    String? backup,
    Map<String, dynamic>? legacy,
    bool startupEnabled = true,
    bool settle = true,
  }) async {
    final root = Directory.systemTemp.createTempSync('focustrack-e2e-');
    final dir = Directory('${root.path}\\FocusTrack');
    if (seed != null || raw != null) {
      dir.createSync(recursive: true);
      File('${dir.path}\\focustrack.json')
          .writeAsStringSync(raw ?? jsonEncode(seed));
    }
    if (backup != null) {
      File('${dir.path}\\focustrack.json.bak').writeAsStringSync(backup);
    }
    if (legacy != null) {
      Directory('${root.path}\\Daymark').createSync();
      File('${root.path}\\Daymark\\daymark.json')
          .writeAsStringSync(jsonEncode(legacy));
    }
    final app = await loadApp(root);
    // The desktop window is 1280x720; every journey starts at 1280x900.
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = Harness._(root, app)..startupEnabled = startupEnabled;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      harness._handle,
    );
    await tester.pumpWidget(app);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return harness;
  }

  Future<Object?> _handle(MethodCall call) async {
    calls.add(call);
    switch (call.method) {
      case 'startupEnabled':
        return startupEnabled;
      case 'startup':
        if (startupFailure != null) throw startupFailure!;
        startupEnabled = call.arguments as bool;
      case 'theme':
        // Title-bar theme ("light" | "dark" | "system"); recorded only.
        break;
    }
    return null;
  }

  /// Delivers a native event ("skip", "logNow", "open", "quit") as the
  /// runner would.
  void emit(WidgetTester tester, String event) =>
      tester.binding.channelBuffers.push(
        native.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall(event)),
        (_) {},
      );

  /// The primary file's read-only attribute: the store's replace step fails.
  void setReadOnly(bool readOnly) {
    final result = Process.runSync('attrib', [
      readOnly ? '+R' : '-R',
      file.path,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      null,
    );
    if (file.existsSync()) setReadOnly(false);
    root.deleteSync(recursive: true);
  }
}

Map<String, dynamic> seedData({
  String? dayStartedOn,
  DateTime? nextPrompt,
  int intervalMinutes = 60,
  Map<String, dynamic> days = const {},
  List<dynamic> todos = const [],
  Map<String, dynamic>? taskDays,
}) => {
  'version': 1,
  'days': days,
  'todos': todos,
  'intervalMinutes': intervalMinutes,
  'nextPrompt': (nextPrompt ?? DateTime.now().add(const Duration(hours: 1)))
      .toIso8601String(),
  'startupInitialized': true,
  'dayStartedOn': ?dayStartedOn,
  'taskDays': ?taskDays,
};

Map<String, dynamic> note(DateTime at, String text) => {
  'at': at.toIso8601String(),
  'text': text,
};

/// [minutes] before [now], compressed after midnight so the note stays on
/// today and never lies in the future.
DateTime minutesAgo(DateTime now, int minutes) {
  final sinceMidnight = now
      .difference(DateTime(now.year, now.month, now.day))
      .inMinutes;
  final scale = sinceMidnight > 200 ? 1.0 : sinceMidnight / 201;
  return now.subtract(Duration(minutes: (minutes * scale).floor()));
}

/// Pumps real frames until [done] holds (live binding: real time passes).
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final end = DateTime.now().add(timeout);
  while (!done()) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('Condition not met within $timeout');
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

/// Types into [field] and checks the result. `showKeyboard` only attaches a
/// text input connection when the binding's `focusedEditable` changes, so a
/// second entry into the same field after it lost focus (a button tap, a
/// submit) would go to a closed connection and leave the field empty.
Future<void> typeInto(WidgetTester tester, Finder field, String text) async {
  tester.binding.focusedEditable = null;
  await tester.pump();
  await tester.enterText(field, text);
  await tester.pump();
  final editable = find.descendant(
    of: field,
    matching: find.byType(EditableText),
  );
  expect(tester.widget<EditableText>(editable).controller.text, text);
}

TextField promptField(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

bool buttonEnabled(WidgetTester tester, String label) => tester
    .widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .enabled;

Future<String> clipboardText() async =>
    (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';

/// The first [count] "Working on…" chips are fully inside the popup width.
void expectChipsVisible(WidgetTester tester, double width, {int count = 2}) {
  for (var i = 0; i < count; i++) {
    final chip = find.byKey(ValueKey('task-chip-$i'));
    expect(chip, findsOneWidget);
    final rect = tester.getRect(chip);
    expect(rect.left, greaterThanOrEqualTo(0), reason: 'chip $i');
    expect(rect.right, lessThanOrEqualTo(width), reason: 'chip $i');
  }
  // The first chip is not the only one shown (regression: one 380px chip).
  expect(
    tester.getRect(find.byKey(const ValueKey('task-chip-0'))).top,
    tester.getRect(find.byKey(const ValueKey('task-chip-1'))).top,
  );
}
