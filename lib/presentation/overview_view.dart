import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import 'components.dart';
import 'day_timeline.dart';
import 'glance_widgets.dart';
import 'todo_panel.dart';
import 'week_strip.dart';

/// Dashboard page 0 ("Today"): the date, the at-a-glance rings, the week
/// strip, then today's list beside today's timeline with the note composer
/// under the timeline.
class OverviewView extends StatelessWidget {
  const OverviewView({super.key, required this.model, required this.narrow});
  final WorkspaceController model;
  final bool narrow;
  @override
  Widget build(BuildContext context) => dashboard(context);

  Widget dashboard(BuildContext context) {
    final list = TodoPanel(model: model);
    final timeline = timelinePanel(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          longDayLabel(model.today),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 20),
        GlanceRow(model: model),
        // Narrow keeps today's list near the top; the week strip moves under
        // the timeline.
        if (!narrow) ...[const SizedBox(height: 16), WeekStrip(model: model)],
        const SizedBox(height: 24),
        if (narrow) ...[
          list,
          const SizedBox(height: 16),
          timeline,
          const SizedBox(height: 16),
          WeekStrip(model: model),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: list),
              const SizedBox(width: 24),
              Expanded(flex: 6, child: timeline),
            ],
          ),
      ],
    );
  }

  Widget timelinePanel(BuildContext context) {
    final entries = model.store.activitiesForDay(model.today);
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            'Timeline',
            count: entries.isEmpty
                ? null
                : '(${entries.length} ${entries.length == 1 ? 'note' : 'notes'})',
          ),
          const SizedBox(height: 16),
          DayTimeline(
            entries: entries,
            now: DateTime.now(),
            emptyText: 'No notes yet today.',
          ),
          const SizedBox(height: 16),
          composer(context),
        ],
      ),
    );
  }

  Widget composer(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const ValueKey('note-field'),
        controller: model.note,
        minLines: 2,
        maxLines: 6,
        maxLength: 4000,
        decoration: const InputDecoration(
          hintText: 'What are you working on?',
          counterText: '',
        ),
      ),
      errorView(model),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Text(
              'Logging here doesn’t move the next check-in.',
              style: body(12, color: context.palette.muted),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: model.busy ? null : () => model.logNote(),
            child: const Text('Log'),
          ),
        ],
      ),
    ],
  );
}
