import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/date_labels.dart';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _year(DateTime d) => d.year == DateTime.now().year ? '' : ' ${d.year}';

/// "Tuesday 1 December" (year added outside the current year).
String longDayLabel(String key) {
  final d = DateTime.parse(key);
  return '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}${_year(d)}';
}

/// "Mon 30 Nov" (year added outside the current year).
String shortDayLabel(String key) {
  final d = DateTime.parse(key);
  return '${_weekdays[d.weekday - 1].substring(0, 3)} ${d.day} '
      '${_months[d.month - 1].substring(0, 3)}${_year(d)}';
}

/// Origin-day chip on a carried task: marigold fill with ink text while the
/// task is open ("needs attention"); a quiet ruled chip once it is [done].
Widget carriedChip(String day, {bool done = false}) => Builder(
  builder: (context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: done ? p.paper : p.marigold,
        border: done ? Border.all(color: p.rule) : null,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'from ${shortDayLabel(day)}',
        style: body(
          12,
          weight: FontWeight.w600,
          color: done ? p.muted : p.onMarigold,
        ),
      ),
    );
  },
);

/// Surface panel: 12px radius, 1px rule border, one soft shadow level
/// (the palette's softShadow, the single level allowed by ui.md).
Widget panel(Widget child, {EdgeInsets padding = const EdgeInsets.all(24)}) =>
    Builder(
      builder: (context) {
        final p = context.palette;
        return Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: p.surface,
            border: Border.all(color: p.rule),
            borderRadius: BorderRadius.circular(12),
            boxShadow: p.softShadow,
          ),
          child: Material(type: MaterialType.transparency, child: child),
        );
      },
    );

/// "December 2026" (heatmap header).
String monthLabel(DateTime month) =>
    '${_months[month.month - 1]} ${month.year}';

/// "Mon" for a day key.
String weekdayShort(String key) =>
    _weekdays[DateTime.parse(key).weekday - 1].substring(0, 3);

/// Section heading with an optional inline count, e.g. "Today's list  3 left".
Widget heading(String text, {String? count, double size = 20}) => Builder(
  builder: (context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: text),
        if (count != null)
          TextSpan(
            text: '  $count',
            style: display(
              size - 4,
              color: context.palette.muted,
              weight: FontWeight.w400,
            ),
          ),
      ],
    ),
    style: display(size),
  ),
);

Widget errorView(WorkspaceController model) => model.error == null
    ? const SizedBox.shrink()
    : Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            model.error!,
            style: body(12, color: context.palette.errorRed),
          ),
        ),
      );

Widget datePicker(BuildContext context, WorkspaceController model) =>
    OutlinedButton.icon(
      onPressed: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: DateTime.parse(model.selected),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
        );
        if (date != null) model.selectDay(dayKey(date));
      },
      icon: const Icon(Icons.calendar_today_outlined, size: 16),
      label: const Text('Pick a date'),
    );

/// One quiet line for an empty list; no illustration.
Widget emptyLine(String text) => Builder(
  builder: (context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(text, style: body(14, color: context.palette.muted)),
  ),
);

/// Empty state with a tonal icon badge and one actionable line.
Widget emptyState(IconData icon, String text) => Builder(
  builder: (context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.paper,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: p.muted, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(text, style: body(14, color: p.muted)),
          ),
        ],
      ),
    );
  },
);
