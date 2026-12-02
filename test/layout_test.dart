import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/app/app_theme.dart';
import 'package:focustrack/main.dart';
import 'package:focustrack/store.dart';

import 'support/screenshot_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Real fonts (MaterialIcons, Segoe UI, Bahnschrift, Consolas; ui.md).
  setUpAll(
    () => loadAppFonts(
      requireIcons: Platform.environment['UI_SCREENSHOTS'] == '1',
    ),
  );
  testWidgets('Responsive pages and popup remain aligned with larger text', (
    tester,
  ) async {
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-layout-'),
    ))!;
    final store = ScreenshotStore(directory);
    store.data['startupInitialized'] = true;
    final today = dayKey(DateTime.now());
    store.data['dayStartedOn'] = today;
    final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    store.data['taskDays'] = <String, dynamic>{
      // Finished tasks stay on their day (shown read-only on the Days page).
      yesterday: [
        {'text': 'Send the weekly status mail', 'done': true},
      ],
      today: [
        {'text': 'Review the next sprint plan with the team', 'done': false},
        {
          'text': 'Draft the Q1 hiring plan',
          'done': false,
          'carriedFrom': yesterday,
        },
        {
          'text': 'Follow up on engineering blockers',
          'done': true,
          'carriedFrom': yesterday,
        },
      ],
    };
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      (call) async => call.method == 'startupEnabled' ? true : null,
    );
    final boundaryKey = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: FocusTrackApp(store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull);
      if (Platform.environment['UI_SCREENSHOTS'] != '1') return;
      await writeBoundaryPng(tester, boundaryKey, 'work/screenshots/$name.png');
    }

    await tester.runAsync(() async {
      final now = DateTime.now();
      // Relative to now (never in the future) so relative labels, the gap
      // marker and the now marker render as they would for a real day.
      await store.log(
        'Planned priorities and reviewed the team backlog.',
        at: minutesAgo(now, 200),
      );
      await store.log(
        'Resolved a blocker and reviewed implementation options.',
        at: minutesAgo(now, 160),
      );
      await store.log(
        'Documented decisions and followed up on action items.',
        at: minutesAgo(now, 20),
      );
      await store.log(
        'Shipped the release notes.',
        at: DateTime(now.year, now.month, now.day - 1, 16, 30),
      );
    });
    // Seed writes are done: Preferences now shows a neutral data path
    // (no Windows user name in public screenshots). Off again before Log.
    store.neutralPath = true;
    await tester.tap(find.byTooltip('Days'));
    await tester.pumpAndSettle();
    await capture('reports');
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    await capture('reports-previous-month');
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Today'));
    await tester.pumpAndSettle();
    await capture('overview');
    await tester.tap(find.byTooltip('Preferences'));
    await tester.pumpAndSettle();
    await capture('preferences');
    await tester.ensureVisible(find.text('Preview check-in'));
    await tester.pumpAndSettle();
    await capture('preferences-preview');
    for (final size in [const Size(800, 700), const Size(760, 600)]) {
      await tester.binding.setSurfaceSize(size);
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      await tester.pumpAndSettle();
      await capture('preferences-narrow');
      await tester.tap(find.byTooltip('Today'));
      await tester.pumpAndSettle();
      await capture('overview-narrow');
      await tester.tap(find.byTooltip('Days'));
      await tester.pumpAndSettle();
      await capture('reports-narrow');
      await tester.tap(find.byTooltip('Preferences'));
      await tester.pumpAndSettle();
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Preview check-in'));
    await tester.tap(find.text('Preview check-in'));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(460, 380));
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    await tester.pumpAndSettle();
    await capture('activity-popup');
    await tester.enterText(
      find.byType(TextField),
      'Reviewed priorities with the engineering team.',
    );
    store.neutralPath = false;
    await tester.runAsync(() => tester.tap(find.text('Log')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    await capture('checklist-popup');
    await tester.pumpWidget(const SizedBox());
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.binding.setSurfaceSize(null);
    await tester.runAsync(() => directory.delete(recursive: true));
  });

  testWidgets('Empty first day renders the planning state without clipping', (
    tester,
  ) async {
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('focustrack-empty-'),
    ))!;
    final store = ScreenshotStore(directory);
    store.data['startupInitialized'] = true;
    store.data['dayStartedOn'] = dayKey(DateTime.now());
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      native,
      (call) async => call.method == 'startupEnabled' ? true : null,
    );
    final boundaryKey = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: FocusTrackApp(store: store),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull);
      if (Platform.environment['UI_SCREENSHOTS'] != '1') return;
      await writeBoundaryPng(tester, boundaryKey, 'work/screenshots/$name.png');
    }

    expect(find.text('Plan your day: add the first task.'), findsOneWidget);
    expect(find.text('No tasks yet'), findsOneWidget);
    await capture('overview-empty');
    await tester.binding.setSurfaceSize(const Size(760, 600));
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    await tester.pumpAndSettle();
    await capture('overview-empty-narrow');
    await tester.tap(find.byTooltip('Days'));
    await tester.pumpAndSettle();
    await capture('reports-empty-narrow');
    await tester.pumpWidget(const SizedBox());
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.binding.setSurfaceSize(null);
    await tester.runAsync(() => directory.delete(recursive: true));
  });

  // Owner request 2026-12-02: Preferences used only 760px of a 1920px page;
  // and a Light / Dark / System default theme. Both themes, wide and narrow.
  for (final theme in ['light', 'dark']) {
    testWidgets('Preferences columns and pages render in the $theme theme', (
      tester,
    ) async {
      final directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('focustrack-theme-layout-'),
      ))!;
      final store = ScreenshotStore(directory);
      store.data['startupInitialized'] = true;
      store.data['themeMode'] = theme;
      final today = dayKey(DateTime.now());
      final yesterday = dayKey(
        DateTime.now().subtract(const Duration(days: 1)),
      );
      store.data['dayStartedOn'] = today;
      store.data['taskDays'] = <String, dynamic>{
        yesterday: [
          {'text': 'Send the weekly status mail', 'done': true},
        ],
        today: [
          {'text': 'Review the next sprint plan with the team', 'done': false},
          {
            'text': 'Draft the Q1 hiring plan',
            'done': false,
            'carriedFrom': yesterday,
          },
          {'text': 'Follow up on engineering blockers', 'done': true},
        ],
      };
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        native,
        (call) async => call.method == 'startupEnabled' ? true : null,
      );
      await tester.runAsync(() async {
        final now = DateTime.now();
        await store.log(
          'Planned priorities and reviewed the team backlog.',
          at: minutesAgo(now, 200),
        );
        await store.log(
          'Documented decisions and followed up on action items.',
          at: minutesAgo(now, 20),
        );
      });
      final boundaryKey = GlobalKey();
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: FocusTrackApp(store: store),
        ),
      );
      await tester.pumpAndSettle();
      // Start-up and seed writes are done: neutral data path on every
      // preferences-* render (no Windows user name). Off before the popup Log.
      store.neutralPath = true;
      Future<void> capture(String name) async {
        expect(tester.takeException(), isNull);
        if (Platform.environment['UI_SCREENSHOTS'] != '1') return;
        await writeBoundaryPng(
          tester,
          boundaryKey,
          'work/screenshots/$name.png',
        );
      }

      final dark = theme == 'dark';
      final suffix = dark ? '-dark' : '-light';
      expect(
        themeBrightness(tester),
        dark ? Brightness.dark : Brightness.light,
      );
      if (dark) await capture('overview-dark');

      await tester.tap(find.byTooltip('Preferences'));
      await tester.pumpAndSettle();
      final twoColumns = find.byKey(const ValueKey('preferences-two-columns'));
      Finder column(String side) => find.byKey(ValueKey('preferences-$side'));
      Finder inColumn(String side, String text) =>
          find.descendant(of: column(side), matching: find.text(text));
      for (final size in const [Size(1920, 1080), Size(1280, 900)]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
        expect(twoColumns, findsOneWidget, reason: '$size');
        for (final text in ['Check-ins', 'Appearance']) {
          expect(inColumn('left', text), findsOneWidget);
        }
        for (final text in [
          'Start with Windows',
          'Your data',
          'Preview the check-in popup',
        ]) {
          expect(inColumn('right', text), findsOneWidget);
        }
        // No 760px cap: the two columns share the page width.
        expect(tester.getRect(twoColumns).width, greaterThan(900));
        final left = tester.getRect(column('left'));
        final right = tester.getRect(column('right'));
        expect(left.top, right.top);
        expect(right.left - left.right, 24);
        // The version label sits below both columns, at the page's left edge.
        final version = tester.getRect(
          find.text('FocusTrack 1.3.0  •  Windows  •  Offline'),
        );
        expect(version.left, left.left);
        expect(version.top, greaterThan(math.max(left.bottom, right.bottom)));
        await capture('preferences-${size.width.toInt()}$suffix');
      }
      await tester.binding.setSurfaceSize(const Size(760, 600));
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      await tester.pumpAndSettle();
      expect(twoColumns, findsNothing);
      expect(find.text('Appearance'), findsOneWidget);
      await capture('preferences-760$suffix');
      await tester.ensureVisible(find.byKey(const ValueKey('theme-system')));
      await tester.pumpAndSettle();
      await capture('preferences-760-appearance$suffix');
      tester.platformDispatcher.clearTextScaleFactorTestValue();

      if (dark) {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Days'));
        await tester.pumpAndSettle();
        await capture('reports-dark');
        await tester.binding.setSurfaceSize(const Size(760, 600));
        tester.platformDispatcher.textScaleFactorTestValue = 1.25;
        await tester.pumpAndSettle();
        await capture('reports-narrow-dark');
        await tester.tap(find.byTooltip('Today'));
        await tester.pumpAndSettle();
        await capture('overview-narrow-dark');
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        await tester.tap(find.byTooltip('Preferences'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Preview check-in'));
        await tester.pumpAndSettle();
        await capture('preferences-preview-dark');
        await tester.tap(find.text('Preview check-in'));
        await tester.pumpAndSettle();
        await tester.binding.setSurfaceSize(const Size(460, 380));
        tester.platformDispatcher.textScaleFactorTestValue = 1.25;
        await tester.pumpAndSettle();
        expect(themeBrightness(tester), Brightness.dark);
        await capture('activity-popup-dark');
        await tester.enterText(
          find.byType(TextField),
          'Reviewed priorities with the engineering team.',
        );
        store.neutralPath = false;
        await tester.runAsync(() => tester.tap(find.text('Log')));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await tester.pumpAndSettle();
        expect(find.text('Today’s list'), findsOneWidget);
        expect(themeBrightness(tester), Brightness.dark);
        await capture('checklist-popup-dark');
      }
      await tester.pumpWidget(const SizedBox());
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        native,
        null,
      );
      await tester.binding.setSurfaceSize(null);
      await tester.runAsync(() => directory.delete(recursive: true));
    });
  }
  // Tests host as Android (padded targets); Windows defaults to shrinkWrap,
  // so build the theme as Windows to check the 44px minimum holds there.
  testWidgets('Checkboxes and day chips keep 44px targets on Windows', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      final theme = buildAppTheme();
      expect(theme.platform, TargetPlatform.windows);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(value: false, onChanged: (_) {}),
                ChoiceChip(
                  label: const Text('1 Dec'),
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      final checkbox = tester.getSize(find.byType(Checkbox));
      expect(checkbox.width, greaterThanOrEqualTo(44));
      expect(checkbox.height, greaterThanOrEqualTo(44));
      final chip = tester.getSize(find.byType(ChoiceChip));
      expect(chip.height, greaterThanOrEqualTo(44));
      expect(chip.width, greaterThanOrEqualTo(44));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

/// [minutes] before [now], compressed after midnight so the note stays on
/// today and never lies in the future.
DateTime minutesAgo(DateTime now, int minutes) {
  final sinceMidnight = now
      .difference(DateTime(now.year, now.month, now.day))
      .inMinutes;
  final scale = sinceMidnight > 200 ? 1.0 : sinceMidnight / 201;
  return now.subtract(Duration(minutes: (minutes * scale).floor()));
}

/// Brightness of the theme around the first Scaffold (popup or dashboard).
Brightness themeBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;
