// README demo video frames (scripts/demo-video.ps1 turns them into MP4/GIF).
// Skipped unless DEMO_FRAMES=1, so `flutter test` and verify.ps1 never run it.
//
// Renders the real FocusTrackApp with the real Windows fonts into a 1280x800
// "demo frame": the app window (or, for check-ins, the real 460x380 popup on
// a neutral fake desktop), a caption bar, and a soft pointer that moves to a
// control before tester.tapAt taps exactly there. Fictional sample data only,
// a temp store and a mocked native channel; the data path is shown neutral
// (ScreenshotStore). Output: work/demo/frames/NNNNN.png, one PNG per drawn
// frame, plus work/demo/frames.ffconcat (hold durations at 30 fps) and
// work/demo/scenes.txt (scene timestamps).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/app/app_theme.dart';
import 'package:focustrack/app/focustrack_app.dart';
import 'package:focustrack/domain/date_labels.dart';
import 'package:focustrack/platform/windows_desktop.dart';
import 'package:focustrack/presentation/components.dart' show shortDayLabel;
import 'package:focustrack/presentation/popup_preview.dart';

import 'support/screenshot_support.dart';

const canvas = Size(1280, 800);
const captionHeight = 64.0;
const taskbarHeight = 44.0;
const desktopSize = Size(1280, 800 - captionHeight);
const fps = 30;
const step = Duration(milliseconds: 33);
const outDir = 'work/demo';
final popupRect = Rect.fromLTWH(
  desktopSize.width - 460 - 16,
  desktopSize.height - taskbarHeight - 14 - 380,
  460,
  380,
);

enum WindowMode { hidden, dashboard, popup }

class DemoState extends ChangeNotifier {
  WindowMode mode = WindowMode.hidden;
  String caption = '';
  Offset pointer = const Offset(640, 400);
  bool pointerVisible = false;
  double ripple = -1;
  double endCard = 0;
  ui.Image? icon;

  void set(VoidCallback change) {
    change();
    notifyListeners();
  }
}

void main() {
  final enabled = Platform.environment['DEMO_FRAMES'] == '1';
  setUpAll(() async {
    if (enabled) await loadAppFonts(requireIcons: true);
  });

  testWidgets(
    'Demo video frames',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      EditableText.debugDeterministicCursor = true;
      // Real soft shadows (tests draw them as hard outlines by default).
      debugDisableShadows = false;
      try {
        await _Demo(tester).run();
      } finally {
        debugDisableShadows = true;
        EditableText.debugDeterministicCursor = false;
        debugDefaultTargetPlatformOverride = null;
      }
    },
    skip: !enabled,
    timeout: const Timeout(Duration(minutes: 30)),
  );
}

class _Demo {
  _Demo(this.tester);
  final WidgetTester tester;
  final state = DemoState();
  final boundaryKey = GlobalKey();
  late final ScreenshotStore store;
  late final Directory dir;
  bool startup = false;
  final holds = <int>[];
  final scenes = <(int, String)>[];
  int drawn = 0;
  final now = DateTime.now();
  late final today = dayKey(now);
  late final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));

  int get total => holds.fold(0, (a, b) => a + b);
  Offset get trayIcon =>
      tester.getCenter(find.byKey(const ValueKey('tray-icon')));

  Future<void> run() async {
    // The view itself is 1280x800 at 1x, so MediaQuery matches the canvas
    // (setSurfaceSize alone leaves MediaQuery at the 800x600 test default,
    // which would put the shell's snackbar over the rail).
    tester.view
      ..physicalSize = canvas
      ..devicePixelRatio = 1;
    tester.binding.addPersistentFrameCallback((_) => drawn++);
    await tester.runAsync(() async {
      final frames = Directory('$outDir/frames');
      if (await frames.exists()) await frames.delete(recursive: true);
      await frames.create(recursive: true);
      dir = await Directory.systemTemp.createTemp('focustrack-demo-');
      state.icon = await _loadIcon();
    });
    store = ScreenshotStore(dir);
    _seed();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(native, (call) async {
      switch (call.method) {
        case 'startupEnabled':
          return startup;
        case 'startup':
          startup = call.arguments as bool;
        case 'prompt':
          state.set(() => state.mode = WindowMode.popup);
        case 'dismiss':
          state.set(() => state.mode = WindowMode.hidden);
        case 'open':
          state.set(() => state.mode = WindowMode.dashboard);
      }
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (_) async {
      return null;
    });

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: DemoFrame(
          state: state,
          app: FocusTrackApp(store: store),
        ),
      ),
    );
    await _scenes();

    // Write the hold manifest and the scene list.
    await tester.runAsync(() async {
      final concat = StringBuffer('ffconcat version 1.0\n');
      for (final (i, hold) in holds.indexed) {
        concat
          ..writeln("file 'frames/${_name(i + 1)}.png'")
          ..writeln('duration ${(hold / fps).toStringAsFixed(6)}');
      }
      // The concat demuxer needs the last file repeated to keep its duration.
      concat.writeln("file 'frames/${_name(holds.length)}.png'");
      await File('$outDir/frames.ffconcat').writeAsString(concat.toString());
      final list = StringBuffer();
      for (final (frame, caption) in scenes) {
        list.writeln('${_clock(frame)}  $caption');
      }
      list.writeln(
        '${_clock(total)}  end (${holds.length} unique frames, '
        '$total frames at $fps fps)',
      );
      await File('$outDir/scenes.txt').writeAsString(list.toString());
    });
    debugPrint('Demo: ${holds.length} unique frames, ${_clock(total)} long.');

    await tester.pumpWidget(const SizedBox());
    messenger
      ..setMockMethodCallHandler(native, null)
      ..setMockMethodCallHandler(SystemChannels.platform, null);
    state.icon?.dispose();
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 20; attempt++) {
        try {
          await dir.delete(recursive: true);
          break;
        } on FileSystemException {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
    });
    tester.view.reset();
  }

  String _name(int n) => n.toString().padLeft(5, '0');
  String _clock(int frames) {
    final seconds = frames / fps;
    final m = seconds ~/ 60;
    final s = (seconds - m * 60).toStringAsFixed(1).padLeft(4, '0');
    return '$m:$s';
  }

  // ---------------------------------------------------------------- data

  void _seed() {
    final rng = math.Random(11);
    const notes = [
      'Planned the day and cleared the inbox.',
      'Reviewed two pull requests for the export feature.',
      'Sprint planning with the team.',
      'Wrote tests for the invoice parser.',
      'Paired on the search ranking bug.',
      'Updated the onboarding guide.',
      'Design review for the settings page.',
      'Fixed the date picker on narrow screens.',
      'Customer call: walked through the new reports.',
      'Refactored the sync queue.',
      'Drafted release notes for 2.4.',
      'Triaged new bug reports.',
    ];
    const doneTasks = [
      'Reply to the vendor about the renewal',
      'Merge the localisation update',
      'Prepare the sprint demo',
      'Review the accessibility audit',
      'Archive last quarter’s tickets',
      'Update the team wiki',
    ];
    final days = <String, dynamic>{};
    final taskDays = <String, dynamic>{};
    for (var back = 45; back >= 2; back--) {
      final date = DateTime(now.year, now.month, now.day - back);
      if (date.weekday >= DateTime.saturday) continue;
      if (rng.nextInt(8) == 0) continue;
      final count = 1 + rng.nextInt(7);
      var at = date.add(Duration(hours: 9, minutes: rng.nextInt(30)));
      days[dayKey(date)] = [
        for (var i = 0; i < count; i++)
          {
            'at': (at = at.add(
              Duration(minutes: 40 + rng.nextInt(60)),
            )).toIso8601String(),
            'text': notes[rng.nextInt(notes.length)],
          },
      ];
      taskDays[dayKey(date)] = [
        for (var i = 0; i < 1 + rng.nextInt(3); i++)
          {'text': doneTasks[rng.nextInt(doneTasks.length)], 'done': true},
      ];
    }
    final y = DateTime(now.year, now.month, now.day - 1);
    Map<String, dynamic> at(int h, int m, String text) => {
      'at': DateTime(y.year, y.month, y.day, h, m).toIso8601String(),
      'text': text,
    };
    days[yesterday] = [
      at(9, 5, 'Planned the week and cleared the inbox.'),
      at(10, 20, 'Sprint planning: agreed the Q3 roadmap themes.'),
      at(11, 45, 'Reviewed the onboarding checklist with support.'),
      at(14, 10, 'Investigated the flaky login test on CI.'),
      at(15, 30, 'Wrote the weekly status update.'),
      at(16, 50, 'Design review for the reports page.'),
    ];
    taskDays[yesterday] = [
      {'text': 'Send the weekly status update', 'done': true},
      {'text': 'Draft the Q3 roadmap summary', 'done': false},
      {'text': 'Review the onboarding checklist', 'done': true},
      {'text': 'Fix the flaky login test', 'done': false},
      {'text': 'Book the design review', 'done': false},
    ];
    // Earlier today (relative to now, never in the future).
    final since = now.difference(DateTime(now.year, now.month, now.day));
    DateTime ago(int minutes) => now.subtract(
      Duration(minutes: (minutes * math.min(1, since.inMinutes / 200)).floor()),
    );
    days[today] = [
      {
        'at': ago(150).toIso8601String(),
        'text': 'Cleared the inbox and planned the day.',
      },
      {
        'at': ago(70).toIso8601String(),
        'text': 'Reviewed two pull requests for the export feature.',
      },
    ];
    store.data
      ..['startupInitialized'] = true
      // Yesterday: the first frame runs the real start of day (rollover).
      ..['dayStartedOn'] = yesterday
      ..['intervalMinutes'] = 45
      ..['nextPrompt'] = now.add(const Duration(minutes: 45)).toIso8601String()
      // JSON round trip: the same loose types as a file loaded from disk
      // (typed literals would reject the store's own entries).
      ..['days'] = jsonDecode(jsonEncode(days))
      ..['taskDays'] = jsonDecode(jsonEncode(taskDays));
  }

  Future<ui.Image?> _loadIcon() async {
    final ico = File('windows/runner/resources/app_icon.ico');
    if (!await ico.exists()) return null;
    final bytes = await ico.readAsBytes();
    final data = ByteData.sublistView(bytes);
    final count = data.getUint16(4, Endian.little);
    for (var i = 0; i < count; i++) {
      final entry = 6 + 16 * i;
      if (bytes[entry] != 0) continue; // width 0 means 256 px
      final size = data.getUint32(entry + 8, Endian.little);
      final offset = data.getUint32(entry + 12, Endian.little);
      final png = bytes.sublist(offset, offset + size);
      if (png[1] != 0x50 || png[2] != 0x4E || png[3] != 0x47) return null;
      final codec = await ui.instantiateImageCodec(png);
      return (await codec.getNextFrame()).image;
    }
    return null;
  }

  // ------------------------------------------------------------- recording

  Future<void> capture() async {
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Could not save'), findsNothing);
    holds.add(1);
    await writeBoundaryPng(
      tester,
      boundaryKey,
      '$outDir/frames/${_name(holds.length)}.png',
    );
  }

  Future<void> frame() async {
    await tester.pump(step);
    await capture();
  }

  /// Plays [seconds] at 30 fps: every frame Flutter actually draws is
  /// captured, quiet stretches extend the last frame's hold.
  Future<void> hold(double seconds) async {
    for (var i = 0; i < (seconds * fps).round(); i++) {
      final before = drawn;
      await tester.pump(step);
      if (drawn != before || holds.isEmpty) {
        await capture();
      } else {
        holds[holds.length - 1]++;
      }
    }
  }

  /// Pumps until [done]; [record] keeps the frames (else they are cut).
  Future<void> until(bool Function() done, {bool record = true}) async {
    for (var i = 0; i < 90 && !done(); i++) {
      if (record) {
        await frame();
      } else {
        await tester.pump(step);
      }
    }
    expect(done(), isTrue, reason: 'demo step never finished');
    // One more frame so a window change made by the last pump is built
    // (an offstage window's widgets are invisible to finders).
    if (record) {
      await frame();
    } else {
      await tester.pump(step);
    }
  }

  void scene(String caption) {
    scenes.add((total, caption));
    state.set(() => state.caption = caption);
  }

  /// Runs a step that saves: real async time for the file write, with the
  /// real store path (ScreenshotStore shows a neutral one only while frames
  /// render and nothing is being written).
  Future<void> write(Future<void> Function() action) async {
    store.neutralPath = false;
    await tester.runAsync(() async {
      await action();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    store.neutralPath = true;
  }

  Rect get window => switch (state.mode) {
    WindowMode.popup => popupRect,
    _ => Offset.zero & desktopSize,
  };

  /// Scrolls [finder] into view with an animated scroll when it is not.
  Future<void> reveal(Finder finder, {double alignment = 0.4}) async {
    final rect = tester.getRect(finder.first);
    if (rect.top >= window.top + 12 && rect.bottom <= window.bottom - 12) {
      return;
    }
    unawaited(
      Scrollable.ensureVisible(
        tester.element(finder.first),
        alignment: alignment,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      ),
    );
    for (var i = 0; i < 17; i++) {
      await frame();
    }
  }

  Future<void> moveTo(Offset target) async {
    if (!state.pointerVisible) {
      state.set(() {
        state.pointerVisible = true;
        state.pointer = target;
      });
      await frame();
      return;
    }
    final start = state.pointer;
    final n = ((target - start).distance / 60).clamp(6, 18).round();
    for (var i = 1; i <= n; i++) {
      final t = Curves.easeInOutCubic.transform(i / n);
      state.set(() => state.pointer = Offset.lerp(start, target, t)!);
      await frame();
    }
  }

  Future<void> point(Finder finder, {double seconds = 0.8}) async {
    await reveal(finder);
    await moveTo(tester.getCenter(finder.first));
    await hold(seconds);
  }

  /// Moves the pointer to [finder] (or [at]), then a real tap there with a
  /// click ripple. [writes]: the tap saves (see [write]).
  Future<void> click(Finder? finder, {Offset? at, bool writes = false}) async {
    if (finder != null) await reveal(finder);
    final target = at ?? tester.getCenter(finder!.first);
    await moveTo(target);
    await hold(0.1);
    state.set(() => state.ripple = 0);
    if (finder != null) {
      if (writes) {
        await write(() => tester.tapAt(target));
      } else {
        await tester.tapAt(target);
      }
    }
    for (var i = 1; i <= 9; i++) {
      state.set(() => state.ripple = i / 9);
      await frame();
    }
    state.set(() => state.ripple = -1);
  }

  /// Types [text] into [finder] a couple of characters per frame.
  Future<void> type(Finder finder, String text, {String prefix = ''}) async {
    for (var i = 2; ; i += 2) {
      final shown = text.substring(0, math.min(i, text.length));
      await tester.enterText(finder, prefix + shown);
      await frame();
      if (shown.length == text.length) break;
    }
  }

  void emit(String method) => tester.binding.channelBuffers.push(
    'focustrack/windows',
    const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
    (_) {},
  );

  /// Due check-in: the real 10-second timer opens the popup.
  Future<void> dueCheckIn() async {
    store.data['nextPrompt'] = DateTime.now()
        .subtract(const Duration(seconds: 1))
        .toIso8601String();
    await tester.pump(const Duration(seconds: 10));
    await until(() => state.mode == WindowMode.popup, record: false);
  }

  Finder taskCheckbox(String text) => find.descendant(
    of: find.ancestor(of: find.text(text), matching: find.byType(Row)).first,
    matching: find.byType(Checkbox),
  );

  Finder listTileCheckbox(String text) => find.descendant(
    of: find.ancestor(
      of: find.text(text),
      matching: find.byType(CheckboxListTile),
    ),
    matching: find.byType(Checkbox),
  );

  // ---------------------------------------------------------------- scenes

  Future<void> _scenes() async {
    // 1. Start of day.
    scene('Start of day: FocusTrack opens your dashboard once a day');
    await capture();
    await hold(1.0);
    store.neutralPath = false;
    for (var i = 0; i < 100 && state.mode != WindowMode.dashboard; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    store.neutralPath = true;
    expect(state.mode, WindowMode.dashboard);
    expect(store.dayStartedOn, today);
    await hold(1.2);
    scene('Yesterday’s unfinished tasks carry over, tagged “from …”');
    await point(find.text('from ${shortDayLabel(yesterday)}'), seconds: 1.6);
    scene('At a glance: tasks done, the next check-in, notes this week');
    for (final key in ['glance-tasks', 'glance-checkin', 'glance-notes']) {
      await point(find.byKey(ValueKey(key)), seconds: 0.7);
    }
    scene('The week strip, and today’s timeline of notes');
    await point(find.byKey(ValueKey('week-$today')), seconds: 0.9);
    await point(find.text('now'), seconds: 1.2);

    // 2. Tasks.
    scene('Plan the day: type a task and press Enter');
    final taskField = find.byKey(const ValueKey('task-field'));
    await click(taskField);
    await type(taskField, 'Prepare the sprint demo for Friday');
    await hold(0.4);
    await write(() => tester.testTextInput.receiveAction(TextInputAction.done));
    await hold(0.9);
    scene('Tick a task when it’s done; the progress ring follows');
    await reveal(find.byKey(const ValueKey('glance-tasks')), alignment: 0.1);
    await click(taskCheckbox('Fix the flaky login test'), writes: true);
    await hold(1.4);

    // 3. Composer.
    scene('Log a note any time; it lands on today’s timeline');
    final noteField = find.byKey(const ValueKey('note-field'));
    await click(noteField);
    await type(noteField, 'Paired on the export bug; the fix is in review.');
    await hold(0.3);
    await click(find.text('Log'), writes: true);
    await hold(1.2);
    scene('A note from here doesn’t move your next check-in');
    await point(find.text('Next check-in'), seconds: 1.8);

    // 4. Check-in popup.
    scene('Every 45 minutes a check-in pops up, bottom-right');
    await dueCheckIn();
    await hold(1.4);
    scene('Tap a task you’re working on to start the note');
    await click(find.byKey(const ValueKey('task-chip-0')));
    await hold(0.6);
    scene('Edit the note, then Log');
    final promptField = find.byType(TextField);
    final base = tester.widget<TextField>(promptField).controller!.text;
    await type(promptField, ': outline shared with the team', prefix: base);
    await hold(0.3);
    await click(find.text('Log'), writes: true);
    await hold(0.6);
    scene('Then today’s checklist: tick what you finished, and Done');
    await click(listTileCheckbox('Book the design review'), writes: true);
    await hold(0.9);
    await click(find.text('Done'));
    await until(() => state.mode == WindowMode.hidden);
    await hold(0.5);

    // 5. Skip.
    scene('Busy? Skip it; the next check-in comes one interval later');
    await dueCheckIn();
    await hold(0.8);
    await click(find.text('Skip'), writes: true);
    await until(() => state.mode == WindowMode.hidden);
    await hold(0.6);

    // 6. Week strip, heatmap, Days.
    scene('Click the tray icon to open the dashboard again');
    await click(null, at: trayIcon);
    emit('open');
    await until(() => state.mode == WindowMode.dashboard);
    await hold(0.5);
    scene('The week strip opens any earlier day on the Days page');
    final week = find.byKey(ValueKey('week-$yesterday'));
    if (week.evaluate().isNotEmpty) {
      await click(week);
    } else {
      await click(find.byTooltip('Days'));
      await hold(0.4);
      if (find.byKey(ValueKey('heat-$yesterday')).evaluate().isEmpty) {
        await click(find.byTooltip('Previous month'));
      }
      await click(find.byKey(ValueKey('heat-$yesterday')));
    }
    await hold(1.2);
    scene('Days: a month heatmap of your notes; pick any day');
    final earlier = [
      for (var back = 2; back < 12; back++)
        dayKey(DateTime(now.year, now.month, now.day - back)),
    ].where((day) => find.byKey(ValueKey('heat-$day')).evaluate().isNotEmpty);
    final other = earlier.where(
      (day) => store.activitiesForDay(day).length > 2,
    );
    if (other.isNotEmpty) {
      await click(find.byKey(ValueKey('heat-${other.first}')));
      await hold(0.9);
    }
    await click(find.byKey(ValueKey('heat-$yesterday')));
    await hold(0.8);
    scene('Copy a day with times, as bullets or as JSON');
    for (final label in ['Copy with times', 'Copy as bullets', 'Copy JSON']) {
      await click(find.text(label));
      await hold(0.7);
    }
    scene('Search a day’s notes');
    final search = find.byWidgetPredicate(
      (w) =>
          w is TextField && w.decoration?.hintText == 'Search this day’s notes',
    );
    await click(search);
    await type(search, 'review');
    await hold(1.3);
    // Clear it again: the filter outlives the field (the field has no
    // controller), so a later visit would show filtered notes under an
    // empty search box.
    await tester.enterText(search, '');
    await frame();
    scene('Earlier days keep their finished tasks, read-only');
    await point(find.text('Send the weekly status update'), seconds: 1.8);

    // 7. Preferences.
    scene('Preferences: choose how often check-ins come');
    await click(find.byTooltip('Preferences'));
    await hold(0.6);
    await click(find.text('30 min'), writes: true);
    await hold(1.0);
    scene('Or set your own interval and Apply');
    final custom = find.byKey(const ValueKey('custom-interval'));
    await click(custom);
    await tester.enterText(custom, '');
    await type(custom, '25');
    await hold(0.3);
    await click(find.text('Apply interval'), writes: true);
    await hold(1.0);
    scene('Start with Windows: one switch');
    await click(find.byType(Switch), writes: true);
    await hold(0.9);
    scene('Your data stays on this PC, in one JSON file');
    await point(find.byType(SelectableText), seconds: 1.6);
    scene('A live preview of the check-in popup');
    await point(find.byType(PopupPreview), seconds: 1.4);
    await point(find.text('Preview check-in'), seconds: 0.5);

    // 8. Appearance.
    scene('Appearance: Light, Dark or System default');
    await click(find.byKey(const ValueKey('theme-dark')), writes: true);
    await hold(1.2);
    scene('Dark mode: Today');
    await click(find.byTooltip('Today'));
    await hold(1.4);
    scene('Dark mode: Days');
    await click(find.byTooltip('Days'));
    await hold(1.4);
    scene('Dark mode: the check-in popup');
    await click(find.text('Log now'));
    await until(() => state.mode == WindowMode.popup, record: false);
    await moveTo(tester.getCenter(find.byType(TextField)));
    await hold(1.4);
    await click(find.text('Skip'), writes: true);
    await until(() => state.mode == WindowMode.hidden);
    await click(null, at: trayIcon);
    emit('open');
    await until(() => state.mode == WindowMode.dashboard);
    scene('Back to System default');
    await click(find.byTooltip('Preferences'));
    await hold(0.4);
    await click(find.byKey(const ValueKey('theme-system')), writes: true);
    await hold(1.4);

    // 9. End card.
    state.set(() => state.pointerVisible = false);
    scenes.add((total, 'End card'));
    for (var i = 1; i <= 15; i++) {
      state.set(() => state.endCard = i / 15);
      await frame();
    }
    await hold(3.5);
  }
}

// ------------------------------------------------------------------ widgets

class DemoFrame extends StatelessWidget {
  const DemoFrame({super.key, required this.state, required this.app});
  final DemoState state;
  final Widget app;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ListenableBuilder(
      listenable: state,
      child: app,
      builder: (context, app) {
        final popup = state.mode == WindowMode.popup;
        return Stack(
          children: [
            Positioned.fromRect(
              rect: Offset.zero & desktopSize,
              // Not const: rebuilds so the taskbar clock stays current.
              child: FakeDesktop(),
            ),
            Positioned.fromRect(
              rect: popup ? popupRect : Offset.zero & desktopSize,
              child: Offstage(
                offstage: state.mode == WindowMode.hidden,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: popup
                        ? const [
                            BoxShadow(
                              color: Color(0x40000000),
                              blurRadius: 18,
                              spreadRadius: 1,
                            ),
                          ]
                        : const [],
                  ),
                  child: app,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: captionHeight,
              child: CaptionBar(caption: state.caption),
            ),
            if (state.pointerVisible)
              Positioned(
                left: state.pointer.dx - 40,
                top: state.pointer.dy - 40,
                width: 80,
                height: 80,
                child: IgnorePointer(
                  child: CustomPaint(painter: PointerPainter(state.ripple)),
                ),
              ),
            if (state.endCard > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: state.endCard,
                    child: EndCard(icon: state.icon),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

/// Neutral gradient "desktop" with a plain taskbar strip (no wallpaper, no
/// Windows logo or branding).
class FakeDesktop extends StatelessWidget {
  const FakeDesktop({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF6F86A6),
                  Color(0xFFA9B8CB),
                  Color(0xFFD9CDB8),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: taskbarHeight,
          child: Container(
            color: const Color(0xE6202833),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Spacer(),
                for (final color in const [
                  Color(0xFF8DA2BF),
                  Color(0xFF9DB89A),
                  Color(0xFFC9A47E),
                  Color(0xFFA796C4),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .85),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                const Spacer(),
                const AppMark(key: ValueKey('tray-icon'), size: 20),
                const SizedBox(width: 18),
                Text(
                  '${two(now.hour)}:${two(now.minute)}',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 13,
                    color: Color(0xFFE6EAF2),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The FocusTrack mark: ink square with a marigold dot (as in the rail).
class AppMark extends StatelessWidget {
  const AppMark({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: FocusPalette.light.ink,
      borderRadius: BorderRadius.circular(size * .22),
      border: Border.all(color: const Color(0x33FFFFFF)),
    ),
    alignment: Alignment.center,
    child: Container(
      width: size * .36,
      height: size * .36,
      decoration: BoxDecoration(
        color: FocusPalette.light.marigold,
        shape: BoxShape.circle,
      ),
    ),
  );
}

class CaptionBar extends StatelessWidget {
  const CaptionBar({super.key, required this.caption});
  final String caption;

  @override
  Widget build(BuildContext context) => Container(
    color: FocusPalette.light.ink,
    padding: const EdgeInsets.symmetric(horizontal: 32),
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: FocusPalette.light.marigold,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            // The old caption goes at once; the new one fades in.
            layoutBuilder: (current, previous) =>
                Align(alignment: Alignment.centerLeft, child: current),
            child: Text(
              caption,
              key: ValueKey(caption),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Bahnschrift',
                fontSize: 23,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          'FocusTrack',
          style: TextStyle(
            fontFamily: 'Bahnschrift',
            fontSize: 16,
            color: Colors.white.withValues(alpha: .55),
          ),
        ),
      ],
    ),
  );
}

class PointerPainter extends CustomPainter {
  PointerPainter(this.ripple);
  final double ripple;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final marigold = FocusPalette.light.marigold;
    if (ripple >= 0) {
      final t = Curves.easeOutCubic.transform(ripple);
      canvas.drawCircle(
        c,
        12 + 26 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = marigold.withValues(alpha: (1 - ripple) * .9),
      );
      canvas.drawCircle(
        c,
        12 + 26 * t,
        Paint()..color = marigold.withValues(alpha: (1 - ripple) * .18),
      );
    }
    final pressed = ripple >= 0 && ripple < .5;
    // White halo ring so the pointer reads on dark and light pages alike.
    canvas.drawCircle(
      c,
      pressed ? 12 : 14,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Colors.white.withValues(alpha: .75),
    );
    canvas.drawCircle(
      c,
      pressed ? 12 : 14,
      // Mostly see-through, so the control under the pointer stays visible.
      Paint()..color = Colors.white.withValues(alpha: .3),
    );
    canvas.drawCircle(
      c,
      pressed ? 12 : 14,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = FocusPalette.light.ink.withValues(alpha: .85),
    );
  }

  @override
  bool shouldRepaint(PointerPainter old) => old.ripple != ripple;
}

class EndCard extends StatelessWidget {
  const EndCard({super.key, required this.icon});
  final ui.Image? icon;

  @override
  Widget build(BuildContext context) {
    final p = FocusPalette.light;
    return ColoredBox(
      color: p.paper,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 168,
              height: 168,
              child: icon != null
                  ? RawImage(
                      image: icon,
                      width: 168,
                      height: 168,
                      filterQuality: FilterQuality.high,
                    )
                  : const AppMark(size: 168),
            ),
            const SizedBox(height: 28),
            Text(
              'FocusTrack',
              style: TextStyle(
                fontFamily: 'Bahnschrift',
                fontSize: 60,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Offline. Private. Free.',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 26,
                color: p.muted,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border.all(color: p.rule),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                'github.com/Anantha-Gokula-Raman-J/FocusTrack',
                style: TextStyle(
                  fontFamily: 'Consolas',
                  fontSize: 20,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
