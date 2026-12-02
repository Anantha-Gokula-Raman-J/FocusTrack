import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import 'components.dart';
import 'motion.dart';

/// Monday to Sunday of the current week: weekday, date, a notes bar and a
/// done-tasks badge per day. Today is outlined; today and earlier days open
/// the Days page on that day; later days are inert.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.model});
  final WorkspaceController model;

  static const _barHeight = 24.0;

  @override
  Widget build(BuildContext context) {
    final today = model.today;
    final days = model.thisWeek;
    final notes = [for (final day in days) model.notesOn(day)];
    final peak = notes.fold(0, math.max);
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            'This week',
            count: '(${notes.fold(0, (a, b) => a + b)} notes)',
            size: 16,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, day) in days.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: tile(context, day, today, notes[i], peak)),
              ],
            ],
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
    );
  }

  Widget tile(
    BuildContext context,
    String day,
    String today,
    int notes,
    int peak,
  ) {
    final p = context.palette;
    final isToday = day == today;
    final future = day.compareTo(today) > 0;
    final progress = model.progressOn(day);
    final textColor = future ? p.muted : p.ink;
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Column(
        children: [
          Text(
            weekdayShort(day),
            style: body(12, color: p.muted, weight: FontWeight.w600),
          ),
          Text(
            '${DateTime.parse(day).day}',
            style: display(20, color: textColor),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: _barHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: future
                  ? null
                  : AnimatedContainer(
                      duration: motion(context, 450),
                      curve: Curves.easeOutCubic,
                      width: 10,
                      height: notes == 0
                          ? 3
                          : 6 + (_barHeight - 6) * notes / math.max(peak, 1),
                      decoration: BoxDecoration(
                        color: notes == 0
                            ? p.rule
                            : isToday
                            ? p.marigold
                            : p.ink.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          future
              ? const SizedBox(height: 20)
              : badge(p, progress.done, progress.total, isToday),
        ],
      ),
    );
    final label =
        '${longDayLabel(day)}: $notes ${notes == 1 ? 'note' : 'notes'}, '
        '${progress.done} of ${progress.total} tasks done';
    final decoration = BoxDecoration(
      color: isToday ? p.surface : p.paper.withValues(alpha: future ? .5 : 1),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: isToday ? p.ink : Colors.transparent,
        width: isToday ? 2 : 1,
      ),
    );
    if (future) {
      return Semantics(
        label: label,
        excludeSemantics: true,
        child: DecoratedBox(decoration: decoration, child: content),
      );
    }
    return Tooltip(
      message: isToday ? 'Open today on Days' : 'Open ${shortDayLabel(day)}',
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          key: ValueKey('week-$day'),
          color: Colors.transparent,
          child: Ink(
            decoration: decoration,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => model.openDay(day),
              child: content,
            ),
          ),
        ),
      ),
    );
  }

  /// Done-tasks badge: "✓ 2" (or "2/5" for today); a quiet dash when the day
  /// has no tasks.
  Widget badge(FocusPalette p, int done, int total, bool isToday) {
    if (total == 0) {
      return SizedBox(
        height: 20,
        child: Center(
          child: Text('–', style: body(12, color: p.muted)),
        ),
      );
    }
    final allDone = done == total;
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: allDone ? p.ink : p.surface,
        border: Border.all(color: allDone ? p.ink : p.rule),
        borderRadius: BorderRadius.circular(10),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check, size: 12, color: allDone ? p.onInk : p.ink),
            const SizedBox(width: 2),
            Text(
              isToday ? '$done/$total' : '$done',
              style: display(12, color: allDone ? p.onInk : p.ink),
            ),
          ],
        ),
      ),
    );
  }
}
