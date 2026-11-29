import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minder/application/calendar_controller.dart';
import 'package:minder/domain/calendar_period.dart';
import 'package:minder/ui/calendar_screen.dart';
import 'package:minder/ui/calendar_view_bar.dart';
import 'package:minder/ui/tokens.dart';

import 'calendar_fakes.dart';

CalendarController thursday(FakeItems repo) =>
    CalendarController(repo, now: () => DateTime(2026, 11, 26, 10));

Future<CalendarController> showCalendar(
  WidgetTester tester,
  FakeItems repo, {
  CalendarView view = CalendarView.month,
  Size size = const Size(412, 892),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = thursday(repo);
  await c.setView(view);
  await tester.pumpWidget(
    MaterialApp(
      theme: Tokens.theme,
      home: CalendarScreen(controller: c),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });
  setUpAll(loadCalendarFonts);

  test('period titles name the month, the week and the day', () {
    expect(periodTitle(CalendarView.month, DateTime(2026, 11, 26)), (
      title: 'November',
      subtitle: '2026',
    ));
    expect(periodTitle(CalendarView.week, DateTime(2026, 11, 26)), (
      title: '23–29 Nov',
      subtitle: '2026',
    ));
    expect(periodTitle(CalendarView.week, DateTime(2026, 12, 1)), (
      title: '30 Nov – 6 Dec',
      subtitle: '2026',
    ));
    expect(periodTitle(CalendarView.week, DateTime(2026, 12, 31)), (
      title: '28 Dec – 3 Jan',
      subtitle: '2026–2027',
    ));
    expect(periodTitle(CalendarView.day, DateTime(2026, 11, 26)), (
      title: 'Thursday',
      subtitle: '26 Nov 2026',
    ));
  });

  group('View row', () {
    testWidgets('has Day, Week, Month and Today at 44 px', (tester) async {
      await showCalendar(tester, FakeItems());
      for (final label in ['Day', 'Week', 'Month', 'Today']) {
        expect(tester.getSize(find.text(label)).height, lessThan(44));
        final target = find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && (w.properties.button ?? false),
          ),
        );
        expect(tester.getSize(target.first).height, greaterThanOrEqualTo(44));
      }
    });

    testWidgets('marks the current view with a Signal fill', (tester) async {
      await showCalendar(tester, FakeItems());
      Color? fill(String label) => tester
          .widget<Material>(
            find
                .ancestor(of: find.text(label), matching: find.byType(Material))
                .first,
          )
          .color;
      expect(fill('Month'), Tokens.signal);
      expect(fill('Week'), Tokens.panel);
      expect(
        tester.getSemantics(find.text('Month')),
        containsSemantics(isButton: true, isSelected: true, label: 'Month'),
      );
      expect(
        tester.getSemantics(find.text('Week')),
        containsSemantics(isButton: true, isSelected: false, label: 'Week'),
      );
    });

    testWidgets('tapping Week shows the week', (tester) async {
      final c = await showCalendar(tester, FakeItems());
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(c.view, CalendarView.week);
      expect(find.text('23–29 Nov'), findsOneWidget);
      expect(find.byTooltip('Next week'), findsOneWidget);
    });

    testWidgets(
      'Today sits in the view row above the period, not in the agenda',
      (tester) async {
        await showCalendar(tester, FakeItems());
        expect(find.text('Today'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Today')).dy,
          lessThan(tester.getTopLeft(find.text('November')).dy),
        );
      },
    );
  });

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
