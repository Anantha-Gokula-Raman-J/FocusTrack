import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../domain/activity_entry.dart';
import '../domain/date_labels.dart';
import '../domain/day_stats.dart';
import 'motion.dart';

/// A day's notes on a vertical rule, oldest first, so the newest note sits
/// next to the composer. Each note is a soft card; quiet stretches longer
/// than two hours get a gap marker. With [now] set (today only) notes also
/// show how long ago they were logged and the rule ends in the pulsing
/// marigold "now" marker.
class DayTimeline extends StatelessWidget {
  const DayTimeline({
    super.key,
    required this.entries,
    required this.emptyText,
    this.now,
  });
  final List<ActivityEntry> entries;
  final String emptyText;
  final DateTime? now;

  static const _timeWidth = 52.0;
  static const _gap = 12.0;

  /// Vertical centre of a dot, measured from the top of its row; the rule
  /// starts at the first dot and ends at the last one.
  static const _dotCentre = 10.5;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gaps = gapsBefore(entries);
    // Clamped so the marker never reads earlier than a note above it.
    final marker = now == null ? null : timelineNow(entries, now!);
    final rows = <Widget Function(bool first, bool last)>[
      for (final (index, entry) in entries.indexed) ...[
        if (gaps[index] != null)
          (first, last) => row(
            p,
            time: '',
            dot: null,
            dotSize: 0,
            first: first,
            last: last,
            child: gapMarker(p, gaps[index]!),
          ),
        (first, last) => row(
          p,
          time: timeLabel(entry.at.toIso8601String()),
          dot: dot(9, fill: p.surface, border: p.muted),
          dotSize: 9,
          first: first,
          last: last,
          child: noteCard(p, entry, marker),
        ),
      ],
      if (marker != null)
        (first, last) => row(
          p,
          time: timeLabel(marker.toIso8601String()),
          timeStyle: display(14),
          dot: PulseDot(time: timeLabel(marker.toIso8601String())),
          dotSize: 13,
          first: first,
          last: last,
          child: Text('now', style: body(14, weight: FontWeight.w600)),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entries.isEmpty)
          Padding(
            padding: EdgeInsets.only(
              left: _timeWidth + _gap,
              bottom: now == null ? 0 : 16,
            ),
            child: Text(emptyText, style: body(14, color: p.muted)),
          ),
        for (final (i, build) in rows.indexed)
          build(i == 0, i == rows.length - 1),
      ],
    );
  }

  /// One note: a tonal card with the relative time (today) and the text.
  Widget noteCard(FocusPalette p, ActivityEntry entry, DateTime? marker) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: p.paper,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (marker != null)
              Text(
                relativeLabel(entry.at, marker),
                style: body(12, color: p.muted),
              ),
            SelectableText(entry.text, style: body(14)),
          ],
        ),
      );

  /// "2 h 15 min gap" between two notes far apart.
  Widget gapMarker(FocusPalette p, Duration gap) => Padding(
    padding: const EdgeInsets.only(top: 1),
    child: Row(
      children: [
        Icon(Icons.more_time_rounded, size: 16, color: p.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '${durationLabel(gap)} gap',
            style: body(12, color: p.muted, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget dot(double size, {required Color fill, required Color border}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 1.5),
        ),
      );

  /// One timeline line: time column, rule with a centred dot (none for gap
  /// markers), content. Each row draws its own rule segment so consecutive
  /// rows join into one line that runs from the first dot to the last.
  Widget row(
    FocusPalette p, {
    required String time,
    required Widget? dot,
    required double dotSize,
    required Widget child,
    required bool first,
    required bool last,
    TextStyle? timeStyle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _timeWidth,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              time,
              style:
                  timeStyle ??
                  display(14, color: p.muted, weight: FontWeight.w400),
            ),
          ),
        ),
        const SizedBox(width: _gap),
        Expanded(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.only(left: 20, bottom: last ? 0 : 12),
                child: child,
              ),
              if (!(first && last))
                Positioned(
                  left: 0,
                  width: 1,
                  top: first ? _dotCentre : 0,
                  bottom: last ? null : 0,
                  height: last ? _dotCentre : null,
                  child: ColoredBox(color: p.rule),
                ),
              if (dot != null)
                Positioned(
                  left: .5 - dotSize / 2,
                  top: _dotCentre - dotSize / 2,
                  child: dot,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
