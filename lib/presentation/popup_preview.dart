import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import 'activity_prompt.dart';

/// Live miniature of the check-in popup for Preferences: the real popup
/// chrome at 460x380, scaled down, showing the current time and today's open
/// tasks. Purely visual (no focus, no input, no semantics of its own).
class PopupPreview extends StatelessWidget {
  const PopupPreview({super.key, required this.model, this.width = 230});
  final WorkspaceController model;
  final double width;

  static const popupSize = Size(460, 380);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final open = model.todayTasks.where((t) => !t.done).toList();
    return Semantics(
      label: 'Preview of the check-in popup',
      excludeSemantics: true,
      child: IgnorePointer(
        child: ExcludeFocus(
          child: Container(
            width: width,
            height: width * popupSize.height / popupSize.width,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: p.popupShadow,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: FittedBox(
              child: SizedBox.fromSize(
                size: popupSize,
                // Fixed text scale: the miniature is a picture of the popup.
                child: MediaQuery.withNoTextScaling(
                  child: popupFrame(
                    header: popupHeader(
                      'Check-in',
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(Icons.close, size: 18, color: p.muted),
                      ),
                    ),
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('What are you working on?', style: display(20)),
                        const SizedBox(height: 12),
                        Container(
                          height: 76,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            border: Border.all(color: p.ink, width: 2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'One line is enough',
                            style: body(14, color: p.muted),
                          ),
                        ),
                        if (open.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          // Same single row as the live popup's chips.
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              spacing: 6,
                              children: [
                                for (final task in open.take(3))
                                  Container(
                                    constraints: const BoxConstraints(
                                      maxWidth: ActivityPrompt.chipMaxWidth,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.paper,
                                      border: Border.all(color: p.rule),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      task.text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: body(13),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    footer: Row(
                      children: [
                        Expanded(
                          child: Text(
                            open.isEmpty
                                ? 'Next: today’s list'
                                : 'Next: today’s list (${open.length} left)',
                            style: body(12, color: p.muted),
                          ),
                        ),
                        _fakeButton(p, 'Skip', filled: false),
                        const SizedBox(width: 8),
                        _fakeButton(p, 'Log', filled: true),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Button look-alikes: real buttons would add focus and tap targets.
  Widget _fakeButton(FocusPalette p, String label, {required bool filled}) =>
      Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? p.ink : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: body(
            14,
            weight: FontWeight.w600,
            color: filled ? p.onInk : p.ink,
          ),
        ),
      );
}
