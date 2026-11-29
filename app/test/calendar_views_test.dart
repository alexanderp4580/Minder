import 'package:flutter_test/flutter_test.dart';
import 'package:minder/application/calendar_controller.dart';
import 'package:minder/domain/calendar_period.dart';

import 'calendar_fakes.dart';

CalendarController thursday(FakeItems repo) =>
    CalendarController(repo, now: () => DateTime(2026, 11, 26, 10));

void main() {
  group('Controller views', () {
    test('week view loads Monday to Monday and steps seven days', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      await c.setView(CalendarView.week);
      expect(repo.requests.last, (
        DateTime(2026, 11, 23),
        DateTime(2026, 11, 30),
      ));
      expect(c.periodDays.first, DateTime(2026, 11, 23));
      expect(c.periodDays, hasLength(7));
      await c.next();
      expect(c.selected, DateTime(2026, 12, 3));
      expect(repo.requests.last, (
        DateTime(2026, 11, 30),
        DateTime(2026, 12, 7),
      ));
      await c.previous();
      expect(c.selected, DateTime(2026, 11, 26));
    });

    test('day view loads one day and steps one day', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      await c.setView(CalendarView.day);
      expect(repo.requests.last, (
        DateTime(2026, 11, 26),
        DateTime(2026, 11, 27),
      ));
      expect(c.periodDays, [DateTime(2026, 11, 26)]);
      await c.previous();
      expect(c.selected, DateTime(2026, 11, 25));
      expect(repo.requests.last, (
        DateTime(2026, 11, 25),
        DateTime(2026, 11, 26),
      ));
    });

    test('switching view keeps the selected day', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      c.select(DateTime(2026, 11, 18));
      await c.setView(CalendarView.day);
      expect(c.periodDays, [DateTime(2026, 11, 18)]);
      await c.setView(CalendarView.month);
      expect(c.month, DateTime(2026, 11));
      expect(c.selected, DateTime(2026, 11, 18));
      expect(repo.requests.last, (
        DateTime(2026, 10, 26),
        DateTime(2026, 12, 7),
      ));
    });

    test(
      'moving the month in month view still selects its first day',
      () async {
        final c = thursday(FakeItems());
        await c.next();
        expect((c.month, c.selected), (DateTime(2026, 12), DateTime(2026, 12)));
      },
    );

    test('goToday keeps the view', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      await c.setView(CalendarView.week);
      await c.next();
      await c.goToday();
      expect(c.view, CalendarView.week);
      expect(c.selected, DateTime(2026, 11, 26));
      expect(repo.requests.last, (
        DateTime(2026, 11, 23),
        DateTime(2026, 11, 30),
      ));
    });

    test('openDay selects the day and shows the day view', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      await c.setView(CalendarView.week);
      await c.openDay(DateTime(2026, 11, 24));
      expect((c.view, c.selected), (CalendarView.day, DateTime(2026, 11, 24)));
      expect(repo.requests.last, (
        DateTime(2026, 11, 24),
        DateTime(2026, 11, 25),
      ));
    });

    test('a superseded week load is ignored', () async {
      final repo = PendingItems();
      final pending = CalendarController(
        repo,
        now: () => DateTime(2026, 11, 26, 10),
      );
      final month = pending.load();
      final week = pending.setView(CalendarView.week);
      repo.requests[1].complete([
        item('w', 'Week item', start: utc(2026, 11, 24, 9)),
      ]);
      await week;
      repo.requests[0].complete([
        item('m', 'Month item', start: utc(2026, 11, 2, 9)),
      ]);
      await month;
      expect(pending.items.map((i) => i.title), ['Week item']);
      expect(pending.loading, isFalse);
      pending.dispose();
    });
  });
}
