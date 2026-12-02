import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/day_stats.dart';
import 'components.dart';
import 'motion.dart';

/// Days page calendar: a Monday-first month grid tinted by notes per day
/// (paper to ink in five steps), a marigold dot on days with unfinished or
/// carried-forward tasks, the selected day outlined and today underlined.
/// Previous/next month buttons page through months up to the current one;
/// tapping a day (today or earlier) selects it.
class MonthHeatmap extends StatelessWidget {
  const MonthHeatmap({super.key, required this.model});
  final WorkspaceController model;

  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final month = model.shownMonth;
    final cells = monthGrid(month.year, month.month);
    final today = model.today;
    final attention = model.attentionDays;
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: month.year <= 2000 && month.month == 1
                    ? null
                    : () => model.shiftMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: motion(context, 180),
                  child: Text(
                    monthLabel(month),
                    key: ValueKey(month),
                    textAlign: TextAlign.center,
                    style: display(16),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: model.canShowNextMonth
                    ? () => model.shiftMonth(1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final cell = ((constraints.maxWidth - _gap * 6) / 7).clamp(
                44.0,
                52.0,
              );
              final width = cell * 7 + _gap * 6;
              return Center(
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final (i, letter) in 'MTWTFSS'.split('').indexed)
                            Padding(
                              padding: EdgeInsets.only(left: i == 0 ? 0 : _gap),
                              child: SizedBox(
                                width: cell,
                                child: Text(
                                  letter,
                                  textAlign: TextAlign.center,
                                  style: body(
                                    12,
                                    color: p.muted,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (var row = 0; row < cells.length ~/ 7; row++)
                        Padding(
                          padding: const EdgeInsets.only(top: _gap),
                          child: Row(
                            children: [
                              for (var col = 0; col < 7; col++)
                                Padding(
                                  padding: EdgeInsets.only(
                                    left: col == 0 ? 0 : _gap,
                                  ),
                                  child: SizedBox.square(
                                    dimension: cell,
                                    child: cells[row * 7 + col] == null
                                        ? null
                                        : dayCell(
                                            context,
                                            cells[row * 7 + col]!,
                                            today,
                                            attention,
                                          ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          legend(p),
        ],
      ),
      padding: const EdgeInsets.all(12),
    );
  }

  Widget dayCell(
    BuildContext context,
    String day,
    String today,
    Set<String> attention,
  ) {
    final p = context.palette;
    final notes = model.notesOn(day);
    final level = heatLevel(notes);
    final fill = p.heat[level];
    // Text on the two strongest fills is onInk (white in light, near-black
    // in dark), on the lighter ones ink.
    final onFill = level >= 3 ? p.onInk : p.ink;
    final future = day.compareTo(today) > 0;
    final selected = day == model.selected;
    final isToday = day == today;
    final number = Text(
      '${DateTime.parse(day).day}',
      style: display(
        14,
        // Days still ahead are inert and drawn faintly.
        color: future ? p.muted.withValues(alpha: .5) : onFill,
        weight: isToday ? FontWeight.w700 : FontWeight.w500,
      ),
    );
    final inner = Stack(
      children: [
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              number,
              if (isToday)
                Container(
                  width: 12,
                  height: 2,
                  margin: const EdgeInsets.only(top: 1),
                  color: onFill,
                ),
            ],
          ),
        ),
        if (attention.contains(day))
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: p.marigold,
                shape: BoxShape.circle,
                border: Border.all(color: p.surface, width: 1),
              ),
            ),
          ),
      ],
    );
    final label =
        '${longDayLabel(day)}: $notes ${notes == 1 ? 'note' : 'notes'}'
        '${attention.contains(day) ? ', open or carried tasks' : ''}'
        '${isToday ? ', today' : ''}';
    return Semantics(
      label: label,
      button: !future,
      selected: selected,
      excludeSemantics: true,
      // The whole cell (outline ring included) is the hit target.
      child: Material(
        key: ValueKey('heat-$day'),
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: future ? null : () => model.selectDay(day),
          child: AnimatedContainer(
            duration: motion(context, 160),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? p.ink : Colors.transparent,
                width: 2,
              ),
            ),
            child: Ink(
              decoration: BoxDecoration(
                color: future ? Colors.transparent : fill,
                borderRadius: BorderRadius.circular(7),
              ),
              child: inner,
            ),
          ),
        ),
      ),
    );
  }

  Widget legend(FocusPalette p) => Wrap(
    spacing: 16,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Fewer notes', style: body(12, color: p.muted)),
          const SizedBox(width: 6),
          for (final color in p.heat)
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                color: color,
                border: color == p.paper ? Border.all(color: p.rule) : null,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          const SizedBox(width: 3),
          Text('More', style: body(12, color: p.muted)),
        ],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: p.marigold,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text('Open or carried tasks', style: body(12, color: p.muted)),
        ],
      ),
    ],
  );
}
