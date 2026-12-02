import 'package:flutter_test/flutter_test.dart';
import 'package:focustrack/domain/activity_entry.dart';
import 'package:focustrack/domain/day_stats.dart';
import 'package:focustrack/domain/todo_item.dart';

ActivityEntry note(int hour, [int minute = 0]) => ActivityEntry(
  at: DateTime(2026, 12, 2, hour, minute),
  text: 'note $hour:$minute',
);

void main() {
  test('Week, recent days and shifts use calendar days', () {
    // Wednesday 2 December 2026: Monday is in November.
    expect(weekOf('2026-12-02'), [
      '2026-11-30',
      '2026-12-01',
      '2026-12-02',
      '2026-12-03',
      '2026-12-04',
      '2026-12-05',
      '2026-12-06',
    ]);
    expect(weekOf('2026-11-30').first, '2026-11-30'); // Monday itself
    expect(weekOf('2026-12-06').first, '2026-11-30'); // Sunday ends the week
    expect(weekOf('2027-01-01').first, '2026-12-28'); // across the year
    expect(daysEnding('2026-03-02', 3), [
      '2026-02-28',
      '2026-03-01',
      '2026-03-02',
    ]);
    // Calendar arithmetic is immune to daylight-saving 23/25-hour days.
    expect(shiftDay('2026-03-28', 2), '2026-03-30');
    expect(shiftDay('2026-10-24', 2), '2026-10-26');
  });

  test('Month grid starts on Monday and fills whole weeks', () {
    final december = monthGrid(2026, 12); // 1 Dec 2026 is a Tuesday
    expect(december.first, isNull);
    expect(december[1], '2026-12-01');
    expect(december.whereType<String>().length, 31);
    expect(december.length % 7, 0);
    expect(december.length, 35);
    final february = monthGrid(2027, 2); // starts Monday, 28 days
    expect(february.length, 28);
    expect(february.first, '2027-02-01');
    final march = monthGrid(2026, 3); // starts Sunday: six blanks
    expect(march.take(6), everyElement(isNull));
    expect(march[6], '2026-03-01');
    expect(march.length, 42);
  });

  test('Heat levels step up with notes per day', () {
    expect(
      [
        for (final n in [-1, 0, 1, 2, 3, 4, 6, 7, 40]) heatLevel(n),
      ],
      [0, 0, 1, 2, 2, 3, 3, 4, 4],
    );
  });

  test('Check-in fraction tracks the elapsed interval', () {
    final now = DateTime(2026, 12, 2, 10);
    const hour = Duration(hours: 1);
    expect(checkInFraction(now: now, next: now.add(hour), interval: hour), 0);
    expect(
      checkInFraction(
        now: now,
        next: now.add(const Duration(minutes: 15)),
        interval: hour,
      ),
      .75,
    );
    expect(
      checkInFraction(
        now: now,
        next: now.subtract(const Duration(minutes: 5)),
        interval: hour,
      ),
      1,
    );
    // A deadline further away than one interval (e.g. after start of day).
    expect(
      checkInFraction(
        now: now,
        next: now.add(const Duration(hours: 3)),
        interval: hour,
      ),
      0,
    );
    expect(checkInFraction(now: now, next: now, interval: Duration.zero), 1);
  });

  test('Note span and gaps describe the day', () {
    expect(noteSpan(const []), isNull);
    final span = noteSpan([note(11), note(9, 10), note(17, 40)])!;
    expect(span.first, DateTime(2026, 12, 2, 9, 10));
    expect(span.last, DateTime(2026, 12, 2, 17, 40));
    final gaps = gapsBefore([note(8), note(10), note(12, 15), note(12, 30)]);
    // Exactly two hours is not a gap; 2 h 15 min is.
    expect(gaps, [null, null, const Duration(hours: 2, minutes: 15), null]);
    expect(gapsBefore(const []), isEmpty);
  });

  test('Duration, relative and per-day labels', () {
    expect(durationLabel(const Duration(hours: 2, minutes: 15)), '2 h 15 min');
    expect(durationLabel(const Duration(hours: 2)), '2 h');
    expect(durationLabel(const Duration(minutes: 45, seconds: 50)), '45 min');
    expect(durationLabel(const Duration(minutes: -5)), '0 min');
    final now = DateTime(2026, 12, 2, 12);
    expect(
      relativeLabel(now.subtract(const Duration(seconds: 30)), now),
      'just now',
    );
    expect(relativeLabel(now.add(const Duration(minutes: 5)), now), 'just now');
    expect(
      relativeLabel(now.subtract(const Duration(minutes: 25)), now),
      '25 min ago',
    );
    expect(
      relativeLabel(now.subtract(const Duration(minutes: 135)), now),
      '2 h ago',
    );
    expect(checkInsPerDay(10), 48);
    expect(checkInsPerDay(45), 10);
    expect(checkInsPerDay(60), 8);
    expect(checkInsPerDay(600), 0);
    expect(checkInsPerDay(0), 0);
  });

  test('Task progress and attention days come from the task lists', () {
    const empty = TaskProgress(0, 0);
    expect(empty.fraction, 0);
    expect(empty.percent, 0);
    final progress = TaskProgress.of(const [
      TodoItem(text: 'a', done: true),
      TodoItem(text: 'b', done: false),
      TodoItem(text: 'c', done: false),
    ]);
    expect((progress.done, progress.total, progress.left), (1, 3, 2));
    expect(progress.percent, 33);
    expect(
      attentionDaysOf({
        // Finished only: no dot.
        '2026-11-27': [const TodoItem(text: 'done', done: true)],
        // Carried away from 30 Nov and 1 Dec; today has open items.
        '2026-12-02': [
          const TodoItem(text: 'x', done: false, carriedFrom: '2026-11-30'),
          const TodoItem(text: 'y', done: true, carriedFrom: '2026-12-01'),
        ],
      }),
      {'2026-12-02', '2026-11-30', '2026-12-01'},
    );
  });

  test('Timeline now marker never reads earlier than a note', () {
    final now = DateTime(2026, 12, 2, 10);
    expect(timelineNow(const [], now), now);
    expect(timelineNow([note(9), note(9, 30)], now), now);
    // A note after now (clock moved back): the marker takes its time.
    expect(
      timelineNow([note(9), note(11, 15), note(10, 30)], now),
      DateTime(2026, 12, 2, 11, 15),
    );
  });
}
