import 'package:flutter_test/flutter_test.dart';
import 'package:minder/domain/calendar_layout.dart';
import 'package:minder/domain/calendar_period.dart';
import 'package:minder/domain/item.dart';

DateTime at(int day, int hour, [int minute = 0]) =>
    DateTime(2026, 11, day, hour, minute);

Item timed(String id, DateTime start, [DateTime? end]) => Item(
  id: id,
  title: id,
  status: ItemStatus.open,
  startAt: start,
  endAt: end,
);

void main() {
  final thursday = DateTime(2026, 11, 26);

  test('periodRange gives a day, a Monday week and the six-week month', () {
    final day = periodRange(CalendarView.day, thursday);
    expect((day.from, day.to), (thursday, DateTime(2026, 11, 27)));
    final week = periodRange(CalendarView.week, thursday);
    expect(
      (week.from, week.to),
      (DateTime(2026, 11, 23), DateTime(2026, 11, 30)),
    );
    final month = periodRange(CalendarView.month, thursday);
    expect(
      (month.from, month.to),
      (DateTime(2026, 10, 26), DateTime(2026, 12, 7)),
    );
  });

  test('stepSelected moves a day, a week or a month', () {
    expect(stepSelected(CalendarView.day, thursday, 1), DateTime(2026, 11, 27));
    expect(
      stepSelected(CalendarView.week, thursday, -1),
      DateTime(2026, 11, 19),
    );
    expect(
      stepSelected(CalendarView.month, thursday, 1),
      DateTime(2026, 12, 1),
    );
    expect(
      stepSelected(CalendarView.month, DateTime(2026, 1, 31), -1),
      DateTime(2025, 12, 1),
    );
  });

  test('periodOffset counts days, weeks and months between periods', () {
    expect(periodOffset(CalendarView.day, thursday, DateTime(2026, 11, 28)), 2);
    expect(periodOffset(CalendarView.week, thursday, DateTime(2026, 12, 7)), 2);
    expect(
      periodOffset(
        CalendarView.week,
        DateTime(2026, 11, 29),
        DateTime(2026, 11, 23),
      ),
      0,
    );
    expect(periodOffset(CalendarView.month, thursday, DateTime(2027, 2, 1)), 3);
    expect(
      periodOffset(CalendarView.month, thursday, DateTime(2026, 10, 31)),
      -1,
    );
    expect(periodDays(CalendarView.week, thursday), [
      for (var d = 23; d <= 29; d++) DateTime(2026, 11, d),
    ]);
  });

  test('date-only and day-long items are all day', () {
    expect(
      isAllDay(
        Item(
          id: 'd',
          title: 'Trip',
          status: ItemStatus.open,
          startDate: thursday,
        ),
      ),
      isTrue,
    );
    expect(isAllDay(timed('a', at(26, 9), at(26, 9, 30))), isFalse);
    expect(isAllDay(timed('b', at(26, 8), at(27, 8))), isTrue);
  });

  test('a block is as tall as its time', () {
    final [block] = layoutDay([timed('s', at(26, 9), at(26, 9, 30))], thursday);
    expect((block.start, block.end, block.drawnEnd), (540, 570, 570));
  });

  test('a block shorter than one line of text draws one line', () {
    final [block] = layoutDay([timed('s', at(26, 9), at(26, 9, 15))], thursday);
    expect((block.start, block.end, block.drawnEnd), (540, 555, 565));
  });

  test('a duration ends the block like an end time', () {
    final call = Item(
      id: 'call',
      title: 'Call',
      status: ItemStatus.open,
      startAt: at(26, 9),
      durationMinutes: 30,
    );
    final [byDuration] = layoutDay([call], thursday);
    final [byEnd] = layoutDay([
      timed('end', at(26, 9), at(26, 9, 30)),
    ], thursday);
    expect(
      (byDuration.start, byDuration.end, byDuration.drawnEnd),
      (byEnd.start, byEnd.end, byEnd.drawnEnd),
    );
    expect(call.timedEnd, at(26, 9, 30));
    final day = Item(
      id: 'day',
      title: 'Day',
      status: ItemStatus.open,
      startAt: at(26, 8),
      durationMinutes: 24 * 60,
    );
    expect(isAllDay(day), isTrue);
  });

  test('back-to-back items stack in one column', () {
    final blocks = layoutDay([
      timed('first', at(26, 9), at(26, 9, 30)),
      timed('second', at(26, 9, 30), at(26, 10)),
      timed('third', at(26, 10), at(26, 10, 30)),
    ], thursday);
    expect(
      [for (final b in blocks) (b.column, b.columns)],
      [(0, 1), (0, 1), (0, 1)],
    );
  });

  test('overlapping drawn extents share columns', () {
    final blocks = layoutDay([
      timed('review', at(26, 10), at(26, 11, 30)),
      timed('call', at(26, 9, 15)),
      timed('dentist', at(26, 9), at(26, 9, 30)),
    ], thursday);
    final byId = {for (final b in blocks) b.item.id: b};
    expect((byId['dentist']!.column, byId['dentist']!.columns), (0, 2));
    expect((byId['call']!.column, byId['call']!.columns), (1, 2));
    expect((byId['review']!.column, byId['review']!.columns), (0, 1));
  });

  test('splits an item across midnight', () {
    final late = timed('late', at(26, 22), at(27, 2));
    final [first] = layoutDay([late], thursday);
    expect((first.start, first.end), (1320, 1440));
    final [second] = layoutDay([late], DateTime(2026, 11, 27));
    expect((second.start, second.end), (0, 120));
  });

  test('a deadline-only item is a block at its deadline', () {
    final rent = Item(
      id: 'r',
      title: 'Pay rent',
      status: ItemStatus.open,
      dueAt: at(26, 17),
    );
    final [block] = layoutDay([rent], thursday);
    expect((block.start, block.end, block.drawnEnd), (1020, 1020, 1045));
  });

  test('all-day items and other days stay out of the day layout', () {
    final blocks = layoutDay([
      Item(
        id: 'd',
        title: 'Trip',
        status: ItemStatus.open,
        startDate: thursday,
      ),
      timed('tomorrow', at(27, 9), at(27, 10)),
    ], thursday);
    expect(blocks, isEmpty);
  });

  test('opening minute follows now, the first item or 08:00', () {
    final week = [for (var d = 23; d < 30; d++) DateTime(2026, 11, d)];
    final dentist = timed('dentist', at(26, 9), at(26, 9, 30));
    expect(openingMinute(week, at(25, 8, 40), [dentist]), 460);
    expect(openingMinute([thursday], at(25, 8, 40), [dentist]), 510);
    expect(openingMinute([thursday], at(25, 8, 40), []), 480);
    expect(openingMinute([DateTime(2026, 11, 25)], at(25, 0, 20), []), 0);
  });

  test('lanes put the longer span first and continue across weeks', () {
    final monday = DateTime(2026, 11, 23);
    final trip = Item(
      id: 'trip',
      title: 'Trip',
      status: ItemStatus.open,
      startDate: DateTime(2026, 11, 21),
      endDate: DateTime(2026, 11, 24),
      dateEnd: DateEnd.inclusive,
    );
    final dentist = timed('dentist', at(23, 9), at(23, 9, 30));
    final spans = assignLanes([dentist, trip], monday, 7);
    final byId = {for (final s in spans) s.item.id: s};
    expect(
      (byId['trip']!.first, byId['trip']!.last, byId['trip']!.lane),
      (0, 1, 0),
    );
    expect((byId['trip']!.before, byId['trip']!.after), (true, false));
    expect((byId['dentist']!.first, byId['dentist']!.lane), (0, 1));
  });
}
