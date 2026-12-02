import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/date_labels.dart';
import '../domain/day_stats.dart';
import 'components.dart';

/// Three summary cards for the selected day on the Days page: notes count,
/// first-to-last note span and tasks done/total. Side by side when there is
/// room, stacked otherwise.
class DaySummary extends StatelessWidget {
  const DaySummary({super.key, required this.model, required this.day});
  final WorkspaceController model;
  final String day;

  @override
  Widget build(BuildContext context) {
    final entries = model.store.activitiesForDay(day);
    final span = noteSpan(entries);
    final progress = model.progressOn(day);
    String time(DateTime t) => timeLabel(t.toIso8601String());
    final cards = [
      stat(
        Icons.notes_rounded,
        'Notes',
        '${entries.length}',
        entries.isEmpty ? 'Nothing logged' : 'logged this day',
      ),
      stat(
        Icons.schedule_rounded,
        'Time span',
        // No spaces around the dash so the span stays on one line.
        span == null ? '–' : '${time(span.first)}–${time(span.last)}',
        span == null
            ? 'No notes logged'
            : '${durationLabel(span.last.difference(span.first))} first to '
                  'last note',
      ),
      stat(
        Icons.task_alt_rounded,
        'Tasks',
        progress.total == 0 ? '–' : '${progress.done} of ${progress.total}',
        progress.total == 0 ? 'No tasks' : 'done',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        Widget card(Widget child) =>
            panel(child, padding: const EdgeInsets.all(14));
        if (constraints.maxWidth < 480) {
          return Column(
            children: [
              for (final (i, c) in cards.indexed) ...[
                if (i > 0) const SizedBox(height: 10),
                card(c),
              ],
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, c) in cards.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: card(c)),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Icon badge and title on top, the value (display role) and a muted
  /// detail under it, each using the card's full width.
  Widget stat(IconData icon, String title, String value, String detail) =>
      Builder(
        builder: (context) {
          final p = context.palette;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: p.paper,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: p.ink),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: body(12, color: p.muted, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(value, style: display(20)),
              Text(detail, style: body(12, color: p.muted)),
            ],
          );
        },
      );
}
