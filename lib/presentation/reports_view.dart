import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/todo_item.dart';
import 'components.dart';
import 'day_summary.dart';
import 'day_timeline.dart';
import 'month_heatmap.dart';

/// Page 1 ("Days"): month heatmap and recent days on the left; on the right
/// the day's summary cards, copy actions, search, timeline, read-only tasks
/// and raw JSON.
class ReportsView extends StatelessWidget {
  const ReportsView({super.key, required this.model});
  final WorkspaceController model;
  @override
  Widget build(BuildContext context) => reports(context);

  /// Days with notes or tasks (plus today and the selected day), newest first.
  List<String> recentDays() => ({
    ...model.store.activityDays,
    ...model.store.taskDays,
    model.today,
    model.selected,
  }.toList()..sort((a, b) => b.compareTo(a))).take(10).toList();

  /// Wide (≥900): heatmap and recent days in a left column beside the detail.
  /// Narrow: heatmap beside recent days (stacked under 640), then the detail.
  Widget reports(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final heatmap = MonthHeatmap(model: model);
      final recent = recentPanel(context, recentDays());
      if (constraints.maxWidth < 900)
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (constraints.maxWidth >= 640)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 380, child: heatmap),
                  const SizedBox(width: 16),
                  Expanded(child: recent),
                ],
              )
            else ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: heatmap,
              ),
              const SizedBox(height: 16),
              recent,
            ],
            const SizedBox(height: 24),
            dayDetail(context),
          ],
        );
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 392,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [heatmap, const SizedBox(height: 16), recent],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(child: dayDetail(context)),
        ],
      );
    },
  );

  /// "Recent days" heading with "Pick a date" (wraps under it when tight)
  /// and the list of recent days.
  Widget recentPanel(BuildContext context, List<String> days) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text('Recent days', style: display(16)),
          datePicker(context, model),
        ],
      ),
      const SizedBox(height: 8),
      panel(
        Column(
          children: [
            for (final day in days)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: dayTile(context.palette, day),
              ),
          ],
        ),
        padding: const EdgeInsets.all(6),
      ),
    ],
  );

  String dayName(String day) =>
      day == model.today ? 'Today' : shortDayLabel(day);

  String noteCount(int n) => '$n ${n == 1 ? 'note' : 'notes'}';

  void select(String day) => model.selectDay(day);

  Widget dayTile(FocusPalette p, String day) {
    final selected = day == model.selected;
    return Material(
      color: selected ? p.ink : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => select(day),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    dayName(day),
                    style: display(16, color: selected ? p.onInk : p.ink),
                  ),
                ),
                Text(
                  noteCount(model.store.activitiesForDay(day).length),
                  style: body(12, color: selected ? p.onInk : p.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget dayDetail(BuildContext context) {
    final p = context.palette;
    final day = model.selected;
    final all = model.store.activitiesForDay(day);
    final query = model.filter.toLowerCase();
    final entries = all
        .where((e) => e.text.toLowerCase().contains(query))
        .toList();
    final tasks = model.store.tasksForDay(day);
    final done = tasks.where((t) => t.done).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          longDayLabel(day),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        DaySummary(model: model, day: day),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: all.isEmpty
                  ? null
                  : () => model.copy(model.store.dailyText(day)),
              child: const Text('Copy with times'),
            ),
            OutlinedButton(
              onPressed: all.isEmpty
                  ? null
                  : () => model.copy(model.store.dailyBullets(day)),
              child: const Text('Copy as bullets'),
            ),
            OutlinedButton(
              onPressed: () => model.copy(model.store.dailyJson(day)),
              child: const Text('Copy JSON'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          // The text lives in the controller, so the box still shows the
          // active filter after leaving Days and coming back.
          controller: model.search,
          onChanged: (value) => model.update(() => model.filter = value),
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search, color: p.muted),
            hintText: 'Search this day’s notes',
          ),
        ),
        const SizedBox(height: 16),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(
                'Timeline',
                count: all.isEmpty
                    ? null
                    : query.isEmpty
                    ? '(${noteCount(all.length)})'
                    : '(${entries.length} of ${noteCount(all.length)})',
              ),
              const SizedBox(height: 16),
              DayTimeline(
                entries: entries,
                emptyText: all.isEmpty
                    ? 'No notes on this day.'
                    : 'No notes match “${model.filter}”.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(
                'Tasks',
                count: tasks.isEmpty ? null : '($done of ${tasks.length} done)',
              ),
              const SizedBox(height: 8),
              if (tasks.isEmpty)
                emptyLine('No tasks on this day.')
              else
                for (final todo in tasks) taskLine(p, todo),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(
            'View raw JSON',
            style: body(14, weight: FontWeight.w600),
          ),
          leading: Icon(Icons.data_object, size: 20, color: p.muted),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border.all(color: p.rule),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                model.store.dailyJson(day),
                style: TextStyle(
                  fontFamily: 'Consolas',
                  fontSize: 12,
                  height: 1.6,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Read-only task line; the popup and dashboard own task editing.
  Widget taskLine(FocusPalette p, TodoItem todo) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: todo.done ? 'Done' : 'Not done',
          child: Icon(
            todo.done ? Icons.check_box : Icons.check_box_outline_blank,
            size: 20,
            color: todo.done ? p.ink : p.muted,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                todo.text,
                style: body(14, color: todo.done ? p.muted : p.ink).copyWith(
                  decoration: todo.done ? TextDecoration.lineThrough : null,
                ),
              ),
              if (todo.carriedFrom != null) ...[
                const SizedBox(height: 4),
                carriedChip(todo.carriedFrom!, done: todo.done),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
