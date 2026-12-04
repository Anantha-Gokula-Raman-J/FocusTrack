import 'dart:io';

import 'package:flutter/material.dart';

import '../data/activity_store.dart';
import '../data/legacy_migration.dart';
import 'focustrack_app.dart';

/// Starts the app over `%APPDATA%` (the working directory when APPDATA is
/// absent). Tests pass [environment] so they never touch the real profile.
Future<void> bootstrap([Map<String, String>? environment]) async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = environment ?? Platform.environment;
  final root = Directory(env['APPDATA'] ?? Directory.current.path);
  runApp(await loadApp(root));
}

/// Migrates legacy data under [root] (normally %APPDATA%), loads
/// `FocusTrack\focustrack.json` and returns the app. A migration or load
/// failure becomes the fatal page; nothing on disk is replaced.
Future<FocusTrackApp> loadApp(Directory root) async {
  final directory = Directory('${root.path}\\FocusTrack');
  final store = FocusTrackStore(directory);
  String? failure;
  try {
    await migrateLegacyData(root);
    await store.load();
  } catch (e) {
    failure = 'Unable to load your data. $e';
  }
  return FocusTrackApp(store: store, failure: failure);
}
