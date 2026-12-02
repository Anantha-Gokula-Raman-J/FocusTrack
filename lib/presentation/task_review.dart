import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/day_stats.dart';
import 'activity_prompt.dart';
import 'components.dart';
import 'motion.dart';

/// Popup body after a successful log: today's list as checkboxes (no delete),
/// "N left" and Done pinned in the footer.
class TaskReview extends StatelessWidget {
  const TaskReview({super.key, required this.model});
  final WorkspaceController model;
  @override
  Widget build(BuildContext context) => taskReviewView(context);

  Widget taskReviewView(BuildContext context) {
    final p = context.palette;
    final day = model.today;
    final tasks = model.todayTasks;
    final progress = TaskProgress.of(tasks);
    return popupFrame(
      header: popupHeader(
        'Note saved',
        IconButton(
          tooltip: 'Close checklist',
          onPressed: model.busy ? null : model.dismiss,
          icon: const Icon(Icons.close, size: 18),
        ),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Today’s list', style: display(20)),
          const SizedBox(height: 4),
          Expanded(
            child: tasks.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: emptyLine('Nothing on today’s list.'),
                  )
                : ListView.builder(
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final todo = tasks[index];
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        value: todo.done,
                        onChanged: model.busy
                            ? null
                            : (value) => model.setTaskDone(
                                day,
                                index,
                                todo,
                                value ?? false,
                              ),
                        title: Text(
                          todo.text,
                          style: body(14, color: todo.done ? p.muted : p.ink)
                              .copyWith(
                                decoration: todo.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                        ),
                        subtitle: todo.carriedFrom == null
                            ? null
                            : Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: carriedChip(
                                    todo.carriedFrom!,
                                    done: todo.done,
                                  ),
                                ),
                              ),
                      );
                    },
                  ),
          ),
          if (model.error != null)
            Flexible(child: SingleChildScrollView(child: errorView(model))),
        ],
      ),
      footer: Row(
        children: [
          Expanded(
            child: tasks.isEmpty
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${progress.done} of ${progress.total} done',
                        style: display(16),
                      ),
                      const SizedBox(height: 6),
                      ProgressBar(value: progress.fraction),
                    ],
                  ),
          ),
          const SizedBox(width: 16),
          FilledButton(
            onPressed: model.busy ? null : model.dismiss,
            child: Text(model.busy ? 'Saving…' : 'Done'),
          ),
        ],
      ),
    );
  }
}
