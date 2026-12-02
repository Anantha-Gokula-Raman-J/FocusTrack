import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/todo_item.dart';
import '../domain/day_stats.dart';
import 'components.dart';
import 'motion.dart';

/// Today's list on the dashboard: check off, remove (with confirmation), add.
class TodoPanel extends StatelessWidget {
  const TodoPanel({super.key, required this.model});
  final WorkspaceController model;
  @override
  Widget build(BuildContext context) => todoPanel(context);

  Widget todoPanel(BuildContext context) {
    final day = model.today;
    final tasks = model.todayTasks;
    final progress = TaskProgress.of(tasks);
    // Carried tasks are grouped at the top; rows keep their stored index.
    final carried = [
      for (final (i, t) in tasks.indexed)
        if (t.carriedFrom != null) (i, t),
    ];
    final planned = [
      for (final (i, t) in tasks.indexed)
        if (t.carriedFrom == null) (i, t),
    ];
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            'Today’s list',
            count: tasks.isEmpty
                ? null
                : progress.left == 0
                ? '(all done)'
                : '(${progress.left} left)',
          ),
          if (tasks.isNotEmpty) ...[
            const SizedBox(height: 10),
            ProgressBar(value: progress.fraction),
          ],
          const SizedBox(height: 8),
          if (tasks.isEmpty)
            emptyState(
              Icons.wb_sunny_outlined,
              'Plan your day: add the first task.',
            )
          else ...[
            if (carried.isNotEmpty) ...[
              groupLabel(
                Icons.history_rounded,
                'Carried over (${carried.length})',
              ),
              for (final (index, todo) in carried)
                taskRow(context, day, index, todo),
              if (planned.isNotEmpty)
                groupLabel(Icons.today_outlined, 'Planned today'),
            ],
            for (final (index, todo) in planned)
              taskRow(context, day, index, todo),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('task-field'),
                  controller: model.task,
                  maxLength: 300,
                  onSubmitted: (_) => model.addTask(),
                  decoration: const InputDecoration(
                    hintText: 'Add a task…',
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Add task',
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: model.busy ? null : model.addTask,
                    child: const Text('Add'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Small muted group heading inside the list ("Carried over (2)").
  Widget groupLabel(IconData icon, String text) => Builder(
    builder: (context) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2, left: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: context.palette.muted),
          const SizedBox(width: 6),
          Text(
            text,
            style: body(
              12,
              color: context.palette.muted,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  /// Checkbox, text and carried chip, Remove. Done rows settle onto a tonal
  /// fill and fade slightly; rows highlight on hover.
  Widget taskRow(BuildContext context, String day, int index, TodoItem todo) =>
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: HoverHighlight(
          color: todo.done ? context.palette.paper : null,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: todo.done,
                onChanged: model.busy
                    ? null
                    : (value) =>
                          model.setTaskDone(day, index, todo, value ?? false),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: AnimatedOpacity(
                  duration: motion(context),
                  opacity: todo.done ? .75 : 1,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 13, bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          todo.text,
                          style:
                              body(
                                14,
                                color: todo.done
                                    ? context.palette.muted
                                    : context.palette.ink,
                              ).copyWith(
                                decoration: todo.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                        ),
                        if (todo.carriedFrom != null) ...[
                          const SizedBox(height: 4),
                          carriedChip(todo.carriedFrom!, done: todo.done),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove task',
                iconSize: 18,
                onPressed: model.busy
                    ? null
                    : () => deleteTask(context, day, index, todo),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      );

  /// The day and item are captured when the row is shown; the controller
  /// refuses the delete if either changed while the dialog was open.
  Future<void> deleteTask(
    BuildContext context,
    String day,
    int index,
    TodoItem todo,
  ) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this task?'),
        content: Text(todo.text, style: body(14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (approved == true) await model.removeTask(day, index, todo);
  }
}
