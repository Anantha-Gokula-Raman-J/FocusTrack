import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import 'components.dart';
import 'motion.dart';

/// Animated circular progress: [track] ring with an ink (or [color]) arc from
/// 12 o'clock, [child] centred and scaled down to fit inside the ring.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.child,
    this.size = 88,
    this.stroke = 8,
    this.color,
    this.track,
  });
  final double value;
  final Widget child;
  final double size;
  final double stroke;
  final Color? color;
  final Color? track;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.clamp(0.0, 1.0).toDouble()),
    duration: motion(context, 600),
    curve: Curves.easeOutCubic,
    builder: (context, fill, _) => CustomPaint(
      painter: _RingPainter(
        fill,
        stroke,
        color ?? context.palette.ink,
        track ?? context.palette.paper,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsets.all(stroke + 6),
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fill, this.stroke, this.color, this.track);
  final double fill;
  final double stroke;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (fill > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * fill,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fill != fill ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}

/// Next check-in ring: fills as the interval elapses (marigold once due).
/// The centre shows the time and the countdown; tapping it is "Log now".
class CheckInRing extends StatelessWidget {
  const CheckInRing({super.key, required this.model, this.size = 88});
  final WorkspaceController model;
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fraction = model.checkInProgress;
    final small = size < 70;
    return Tooltip(
      message: 'Log now',
      child: Semantics(
        button: true,
        label:
            'Next check-in ${model.nextCheckIn}, ${model.countdown}. '
            'Log now',
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: model.busy ? null : model.showPrompt,
            child: ProgressRing(
              value: fraction,
              size: size,
              stroke: small ? 5 : 8,
              color: fraction >= 1 ? p.marigold : p.ink,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(model.nextCheckIn, style: display(small ? 14 : 20)),
                  if (!small)
                    Text(
                      model.countdown.toLowerCase(),
                      style: body(11, color: p.muted),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Seven thin bars (notes per day, oldest first) with weekday initials; the
/// last bar (today) is marigold.
class MiniBars extends StatelessWidget {
  const MiniBars({
    super.key,
    required this.days,
    required this.counts,
    this.height = 40,
  });
  final List<String> days;
  final List<int> counts;
  final double height;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final peak = counts.fold(0, math.max);
    return Semantics(
      label: 'Notes in the last ${days.length} days: ${counts.join(', ')}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, day) in days.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: motion(context, 450),
                      curve: Curves.easeOutCubic,
                      height: counts[i] == 0
                          ? 3
                          : 6 + (height - 6) * counts[i] / math.max(peak, 1),
                      decoration: BoxDecoration(
                        color: i == days.length - 1
                            ? p.marigold
                            : counts[i] == 0
                            ? p.rule
                            : p.ink.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      weekdayShort(day).substring(0, 1),
                      style: body(10, color: p.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "At a glance" row under the date: tasks ring, next check-in ring and notes
/// today with a seven-day chart. Three side-by-side cards; below 840px they
/// become compact (ring above a two-line label), below 480px one per line.
class GlanceRow extends StatelessWidget {
  const GlanceRow({super.key, required this.model});
  final WorkspaceController model;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 16.0;
      final p = context.palette;
      final width = constraints.maxWidth;
      final compact = width < 840 && width >= 480;
      final columns = width >= 480 ? 3 : 1;
      final cardWidth = (width - gap * (columns - 1)) / columns;
      final ring = compact ? 72.0 : 88.0;
      final progress = model.todayProgress;
      final days = model.lastSevenDays;
      final counts = [for (final day in days) model.notesOn(day)];
      final notes = counts.last;
      final cards = [
        card(
          p: p,
          key: const ValueKey('glance-tasks'),
          compact: compact,
          leading: ProgressRing(
            value: progress.fraction,
            size: ring,
            child: Text(
              progress.total == 0 ? '–' : '${progress.percent}%',
              style: display(20),
            ),
          ),
          title: 'Tasks',
          value: progress.total == 0
              ? 'No tasks yet'
              : '${progress.done} of ${progress.total} done',
          detail: progress.total == 0
              ? 'Plan your day below.'
              : progress.left == 0
              ? 'All done.'
              : '${progress.left} left',
        ),
        card(
          p: p,
          key: const ValueKey('glance-checkin'),
          compact: compact,
          leading: CheckInRing(model: model, size: ring),
          title: 'Next check-in',
          value: 'Every ${model.store.intervalMinutes} min',
          detail: 'Tap the ring to log now.',
        ),
        card(
          p: p,
          key: const ValueKey('glance-notes'),
          compact: compact,
          leading: SizedBox(
            width: compact ? 112 : 88,
            height: ring,
            child: Center(
              child: MiniBars(days: days, counts: counts),
            ),
          ),
          title: 'Notes today',
          value: '$notes',
          detail: notes == 1 ? 'note · last 7 days' : 'notes · last 7 days',
        ),
      ];
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final card in cards) SizedBox(width: cardWidth, child: card),
        ],
      );
    },
  );

  /// Wide: ring beside title, value and detail. Compact: ring above the
  /// title and value (the detail is dropped to keep the row short).
  Widget card({
    required FocusPalette p,
    required Key key,
    required bool compact,
    required Widget leading,
    required String title,
    required String value,
    required String detail,
  }) => KeyedSubtree(
    key: key,
    child: panel(
      compact
          ? Column(
              children: [
                leading,
                const SizedBox(height: 10),
                Text(title, style: body(12, color: p.muted)),
                Text(value, textAlign: TextAlign.center, style: display(16)),
              ],
            )
          : Row(
              children: [
                leading,
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: body(12, color: p.muted)),
                      Text(value, style: display(20)),
                      const SizedBox(height: 2),
                      Text(detail, style: body(12, color: p.muted)),
                    ],
                  ),
                ),
              ],
            ),
      padding: EdgeInsets.all(compact ? 14 : 16),
    ),
  );
}
