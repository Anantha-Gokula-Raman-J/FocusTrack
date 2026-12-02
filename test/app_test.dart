import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/app/bootstrap.dart';
import 'package:focustrack/domain/activity_repository.dart';
import 'package:focustrack/domain/date_labels.dart';
import 'package:focustrack/platform/windows_desktop.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  final calls = <MethodCall>[];
  setUp(() async {
    root = await Directory.systemTemp.createTemp('focustrack-app-');
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(native, (call) async {
          calls.add(call);
          return null;
        });
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(native, null);
    await root.delete(recursive: true);
  });

  String primary() => '${root.path}\\FocusTrack\\focustrack.json';

  test('loadApp on a fresh root starts empty and creates the folder', () async {
    final app = await loadApp(root);
    expect(app.failure, isNull);
    expect(app.store.directory.path, '${root.path}\\FocusTrack');
    expect(await app.store.directory.exists(), true);
    expect(app.store.days, isEmpty);
  });

  test('loadApp migrates Daymark data and loads it', () async {
    final today = dayKey(DateTime.now());
    await Directory('${root.path}\\Daymark').create();
    await File('${root.path}\\Daymark\\daymark.json').writeAsString(
      jsonEncode({
        'version': 1,
        'days': {
          today: [
            {'at': DateTime.now().toIso8601String(), 'text': 'Old note'},
          ],
        },
        'todos': [],
        'nextPrompt': DateTime.now().toIso8601String(),
      }),
    );
    final app = await loadApp(root);
    expect(app.failure, isNull);
    expect(app.store.activitiesForDay(today).single.text, 'Old note');
    expect(await File(primary()).exists(), true);
  });

  test('loadApp turns a damaged file without backup into a failure', () async {
    await Directory('${root.path}\\FocusTrack').create();
    await File(primary()).writeAsString('{broken');
    final app = await loadApp(root);
    expect(app.failure, startsWith('Unable to load your data.'));
    expect(app.failure, contains('damaged'));
    // The damaged file is kept and a copy preserved beside it.
    expect(await File(primary()).readAsString(), '{broken');
    final damaged = app.store.directory.listSync().where(
      (f) => f.path.contains('.damaged-'),
    );
    expect(damaged, hasLength(1));
  });

  testWidgets('Fatal page explains the failure and opens the data folder', (
    tester,
  ) async {
    final app = (await tester.runAsync(() async {
      await Directory('${root.path}\\FocusTrack').create();
      await File(primary()).writeAsString('[]');
      return loadApp(root);
    }))!;
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text('Your data didn’t open'), findsOneWidget);
    expect(find.textContaining('Unable to load your data.'), findsOneWidget);
    await tester.tap(find.text('Open data folder'));
    await tester.pump();
    expect(calls.single.method, 'folder');
    expect(calls.single.arguments, app.store.directory.path);
    await tester.pumpWidget(const SizedBox());
  });

  test('WindowsDesktop sends every method on focustrack/windows', () async {
    const desktop = WindowsDesktop();
    await desktop.openFolder('C:\\data');
    await desktop.openDashboard();
    await desktop.showPrompt();
    await desktop.dismiss();
    await desktop.setStartup(false);
    await desktop.setTheme('dark');
    await desktop.quit();
    expect(await desktop.startupEnabled(), false); // null reply -> false
    expect(
      [for (final call in calls) '${call.method}:${call.arguments}'],
      [
        'folder:C:\\data',
        'open:null',
        'prompt:null',
        'dismiss:null',
        'startup:false',
        'theme:dark',
        'quit:null',
        'startupEnabled:null',
      ],
    );
  });

  test('WindowsDesktop.listen maps known events and ignores others', () async {
    const desktop = WindowsDesktop();
    final events = <DesktopEvent>[];
    desktop.listen((event) async => events.add(event));
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Future<void> send(String method) => messenger.handlePlatformMessage(
      native.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
      (_) {},
    );
    for (final method in ['logNow', 'unknown', 'skip', 'open', 'quit']) {
      await send(method);
    }
    expect(events, [
      DesktopEvent.logNow,
      DesktopEvent.skip,
      DesktopEvent.open,
      DesktopEvent.quit,
    ]);
    desktop.listen(null);
    await send('skip');
    expect(events, hasLength(4));
  });

  test('Date labels and the task-list refusal message', () {
    expect(dateLabel('2026-12-02'), '2 Dec 2026');
    expect(timeLabel('2026-12-02T09:05:00.000'), '09:05');
    expect(dayKey(DateTime(2026, 1, 3)), '2026-01-03');
    expect(const TaskListChanged().toString(), TaskListChanged.message);
  });
}
