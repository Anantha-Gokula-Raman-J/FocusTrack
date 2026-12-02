// Shared test-only helpers for widget renders (layout_test UI_SCREENSHOTS
// and the demo video frames in demo_video_test). Not a test file itself.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/data/activity_store.dart';

/// Loads the real fonts the app uses on Windows: MaterialIcons from the
/// Flutter SDK cache, Segoe UI, Bahnschrift and Consolas from
/// C:\Windows\Fonts (never shipped; ui.md). With [requireIcons] a missing
/// icon font is an error (renders would show boxes instead of icons).
Future<void> loadAppFonts({bool requireIcons = false}) async {
  final configFile = File('.dart_tool/package_config.json');
  final config = jsonDecode(await configFile.readAsString());
  final flutter = (config['packages'] as List).firstWhere(
    (p) => p['name'] == 'flutter',
  );
  final flutterPackage = Directory.fromUri(
    configFile.absolute.uri.resolve(flutter['rootUri'] as String),
  );
  final sdk = flutterPackage.uri.resolve('../../');
  final icons = File.fromUri(
    sdk.resolve('bin/cache/artifacts/material_fonts/materialicons-regular.otf'),
  );
  if (!await icons.exists() && requireIcons) {
    throw StateError('Material icon font is required for screenshots.');
  }
  if (await icons.exists()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(
        icons.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    await loader.load();
  }
  for (final (family, files) in [
    ('Segoe UI', ['segoeui.ttf', 'seguisb.ttf', 'segoeuib.ttf']),
    ('Bahnschrift', ['bahnschrift.ttf']),
    ('Consolas', ['consola.ttf']),
  ]) {
    final loader = FontLoader(family);
    for (final name in files) {
      final font = File('C:\\Windows\\Fonts\\$name');
      if (await font.exists()) {
        loader.addFont(
          font.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
        );
      }
    }
    await loader.load();
  }
}

/// Renders the [RepaintBoundary] behind [boundaryKey] to a PNG at [path].
Future<void> writeBoundaryPng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String path,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

/// A store whose displayed data path can be swapped for a neutral one, so
/// public screenshots and the demo video never show the real temp folder
/// (which contains the Windows user name). The store also uses [path] for
/// its own file I/O, so [neutralPath] must only be true while no save is in
/// flight: render with it on, save with it off. (A write attempted with it on
/// would target the neutral path, which normally does not exist, and fail.)
class ScreenshotStore extends FocusTrackStore {
  ScreenshotStore(super.directory);
  bool neutralPath = false;

  @override
  String get path => neutralPath
      ? r'C:\Users\you\AppData\Roaming\FocusTrack\focustrack.json'
      : super.path;
}
