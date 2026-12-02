import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/activity_repository.dart';
import 'activity_prompt.dart';
import 'glance_widgets.dart';
import 'motion.dart';
import 'overview_view.dart';
import 'preferences_view.dart';
import 'reports_view.dart';
import 'task_review.dart';

class Home extends StatefulWidget {
  const Home({super.key, required this.store, this.themeMode});
  final ActivityRepository store;

  /// App-root theme mode the Appearance choice updates (see FocusTrackApp).
  final ValueNotifier<ThemeMode>? themeMode;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late final WorkspaceController model;

  /// Active light or dark palette (the theme can change while running).
  FocusPalette get p => context.palette;
  @override
  void initState() {
    super.initState();
    model = WorkspaceController(
      widget.store,
      themeMode: widget.themeMode,
      onMessage: (text) {
        if (!mounted) return;
        // The newest message replaces any shown or queued one, so quick
        // repeated actions never leave a backlog of stale confirmations.
        // It floats over the page column only: spanning the window would
        // cover the rail's "Log now" button for several seconds.
        final rail = MediaQuery.sizeOf(context).width < 960 ? 80.0 : 220.0;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..removeCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(text),
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.fromLTRB(rail + 24, 0, 24, 16),
            ),
          );
      },
      beforePrompt: () {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
      },
    );
    model.addListener(refresh);
    model.initialize();
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    model.removeListener(refresh);
    model.dispose();
    super.dispose();
  }

  /// Navigation labels; page indices stay 0 Overview, 1 Reports, 2 Preferences.
  static const pages = [
    (Icons.today_outlined, 'Today'),
    (Icons.history_rounded, 'Days'),
    (Icons.tune_rounded, 'Preferences'),
  ];

  @override
  Widget build(BuildContext context) {
    if (model.prompt)
      return model.reviewingTasks
          ? TaskReview(model: model)
          : ActivityPrompt(model: model);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 960;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              sidebar(context, narrow),
              Expanded(
                // Each page gets its own scroll view (keyed by page), so a
                // page always opens at the top; pages cross-fade on switch.
                child: AnimatedSwitcher(
                  duration: motion(context, 220),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, .015),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  child: SingleChildScrollView(
                    key: ValueKey(model.page),
                    // Two pages coexist while fading; neither claims the
                    // primary scroll controller.
                    primary: false,
                    padding: EdgeInsets.all(narrow ? 20 : 32),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: model.page == 0
                            ? OverviewView(model: model, narrow: narrow)
                            : model.page == 1
                            ? ReportsView(model: model)
                            : PreferencesView(model: model),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Navigation rail: app mark and name, pages, and the next check-in ring
  /// with "Log now" pinned to the bottom.
  Widget sidebar(BuildContext context, bool narrow) => Container(
    width: narrow ? 80 : 220,
    decoration: BoxDecoration(
      color: p.surface,
      border: Border(right: BorderSide(color: p.rule)),
    ),
    padding: EdgeInsets.symmetric(vertical: 24, horizontal: narrow ? 12 : 16),
    child: Column(
      crossAxisAlignment: narrow
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: narrow ? 0 : 12),
          child: Row(
            mainAxisSize: narrow ? MainAxisSize.min : MainAxisSize.max,
            children: [
              appMark(),
              if (!narrow) ...[
                const SizedBox(width: 10),
                Expanded(child: Text('FocusTrack', style: display(20))),
              ],
            ],
          ),
        ),
        SizedBox(height: narrow ? 20 : 28),
        for (final (index, (icon, label)) in pages.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: navItem(context, index, icon, label, narrow),
          ),
        const Spacer(),
        checkIn(narrow),
      ],
    ),
  );

  /// App mark: a small ink square with the marigold "now" dot.
  Widget appMark() => Semantics(
    label: 'FocusTrack',
    excludeSemantics: true,
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: p.ink,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: const Alignment(.4, -.4),
      child: Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: p.marigold, shape: BoxShape.circle),
      ),
    ),
  );

  /// Rail item: the selected page gets a tonal pill and a marigold indicator
  /// on its left edge.
  Widget navItem(
    BuildContext context,
    int index,
    IconData icon,
    String label,
    bool narrow,
  ) {
    final selected = model.page == index;
    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => model.update(() {
              model.page = index;
              model.error = null;
            }),
            child: AnimatedContainer(
              duration: motion(context, 180),
              decoration: BoxDecoration(
                color: selected
                    ? p.ink.withValues(alpha: .08)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Stack(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 44,
                      minWidth: 44,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: narrow
                            ? MainAxisSize.min
                            : MainAxisSize.max,
                        children: [
                          Icon(
                            icon,
                            size: 20,
                            color: selected ? p.ink : p.muted,
                          ),
                          if (!narrow) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                label,
                                style: body(
                                  14,
                                  weight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: selected ? p.ink : p.muted,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 10,
                    bottom: 10,
                    child: AnimatedContainer(
                      duration: motion(context, 180),
                      width: selected ? 3 : 0,
                      decoration: BoxDecoration(
                        color: p.marigold,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Rail footer: small check-in ring (tap = Log now) with the countdown,
  /// and a "Log now" button when wide. Narrow: the ring alone.
  Widget checkIn(bool narrow) {
    if (narrow) return CheckInRing(model: model, size: 56);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CheckInRing(model: model, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Next check-in', style: body(12, color: p.muted)),
                    Text(model.countdown, style: display(16)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: model.busy ? null : model.showPrompt,
            child: const Text('Log now'),
          ),
        ],
      ),
    );
  }
}
