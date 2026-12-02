import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/date_labels.dart';
import '../domain/todo_item.dart';
import 'components.dart';

/// Popup body before logging: time header, question, note field; Skip / Log
/// footer stays pinned while the content scrolls (460x380, 440x330, 125%).
class ActivityPrompt extends StatelessWidget {
  const ActivityPrompt({super.key, required this.model});
  final WorkspaceController model;
  @override
  Widget build(BuildContext context) => promptView(context);

  Widget promptView(BuildContext context) {
    final open = model.todayTasks.where((t) => !t.done).toList();
    final left = open.length;
    return popupFrame(
      header: popupHeader(
        'Check-in',
        IconButton(
          tooltip: 'Skip this check-in',
          onPressed: model.busy ? null : model.dismiss,
          icon: const Icon(Icons.close, size: 18),
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('What are you working on?', style: display(20)),
            const SizedBox(height: 12),
            TextField(
              controller: model.promptNote,
              autofocus: true,
              minLines: 3,
              maxLines: 5,
              maxLength: 4000,
              decoration: const InputDecoration(
                hintText: 'One line is enough',
                counterText: '',
              ),
            ),
            if (open.isNotEmpty) taskChips(open),
            errorView(model),
          ],
        ),
      ),
      footer: Row(
        children: [
          Expanded(
            child: Text(
              left == 0
                  ? 'Next: today’s list'
                  : 'Next: today’s list ($left left)',
              style: body(12, color: context.palette.muted),
            ),
          ),
          TextButton(
            onPressed: model.busy ? null : model.dismiss,
            child: const Text('Skip'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: model.busy
                ? null
                : () => model.logNote(fromPrompt: true),
            child: Text(model.busy ? 'Saving…' : 'Log'),
          ),
        ],
      ),
    );
  }

  /// Widest task chip; keeps 2–3 chips visible in the 460px popup.
  static const chipMaxWidth = 180.0;

  /// Today's open tasks as one horizontally scrollable row of chips (each at
  /// most [chipMaxWidth], ellipsis; the tooltip carries the full text);
  /// tapping one starts the note with its text.
  Widget taskChips(List<TodoItem> open) => Builder(
    builder: (context) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Working on…',
            style: body(
              12,
              color: context.palette.muted,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            key: const ValueKey('task-chips'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, task) in open.indexed)
                  Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: chipMaxWidth),
                      child: ActionChip(
                        key: ValueKey('task-chip-$i'),
                        avatar: task.carriedFrom == null
                            ? const Icon(Icons.radio_button_unchecked, size: 16)
                            : const Icon(Icons.history_rounded, size: 16),
                        label: Text(
                          task.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        tooltip: 'Use as note: ${task.text}',
                        onPressed: model.busy
                            ? null
                            : () => model.prefillNote(task.text),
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
}

/// Shared popup chrome: 1px rule frame on surface, pinned header and footer.
Widget popupFrame({
  required Widget header,
  required Widget content,
  required Widget footer,
}) => Builder(
  builder: (context) => Scaffold(
    backgroundColor: context.palette.surface,
    body: Container(
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.rule),
      ),
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: content,
            ),
          ),
          const SizedBox(height: 12),
          Padding(padding: const EdgeInsets.only(right: 8), child: footer),
        ],
      ),
    ),
  ),
);

/// Popup header: the current time (display role) and what this popup is.
Widget popupHeader(String label, Widget close) => Builder(
  builder: (context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(timeLabel(DateTime.now().toIso8601String()), style: display(20)),
      const SizedBox(width: 10),
      Expanded(
        child: Text(label, style: body(14, color: context.palette.muted)),
      ),
      close,
    ],
  ),
);
