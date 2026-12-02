import 'package:flutter/material.dart';

import '../application/workspace_controller.dart';
import '../data/activity_store.dart';
import '../platform/windows_desktop.dart';
import '../presentation/workspace_shell.dart';
import 'app_theme.dart';

class FocusTrackApp extends StatefulWidget {
  const FocusTrackApp({super.key, required this.store, this.failure});
  final FocusTrackStore store;
  final String? failure;

  @override
  State<FocusTrackApp> createState() => _FocusTrackAppState();
}

class _FocusTrackAppState extends State<FocusTrackApp> {
  final _light = buildAppTheme(Brightness.light);
  final _dark = buildAppTheme(Brightness.dark);

  /// Light / Dark / System default (settings.md). The fatal load page has no
  /// trustworthy store, so it follows the system.
  late final themeMode = ValueNotifier(
    widget.failure != null
        ? ThemeMode.system
        : WorkspaceController.themeModeOf(widget.store.themeMode),
  );

  @override
  void dispose() {
    themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: themeMode,
    builder: (context, mode, _) => MaterialApp(
      title: 'FocusTrack',
      debugShowCheckedModeBanner: false,
      theme: _light,
      darkTheme: _dark,
      themeMode: mode,
      // The theme cross-fade stops under reduced motion (ui.md).
      themeAnimationDuration:
          WidgetsBinding
              .instance
              .platformDispatcher
              .accessibilityFeatures
              .disableAnimations
          ? Duration.zero
          : kThemeAnimationDuration,
      home: widget.failure != null
          ? _LoadFailure(store: widget.store, failure: widget.failure!)
          : Home(store: widget.store, themeMode: themeMode),
    ),
  );
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.store, required this.failure});
  final FocusTrackStore store;
  final String failure;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 540),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border.all(color: p.rule),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your data didn’t open', style: display(20)),
                const SizedBox(height: 12),
                SelectableText(failure, style: body(14)),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () =>
                      const WindowsDesktop().openFolder(store.directory.path),
                  child: const Text('Open data folder'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
