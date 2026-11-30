import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minder/application/calendar_controller.dart';
import 'package:minder/data/wire.dart';
import 'package:minder/domain/calendar_period.dart';
import 'package:minder/domain/item.dart';
import 'package:minder/ui/calendar_day_view.dart';
import 'package:minder/ui/calendar_month_view.dart';
import 'package:minder/ui/calendar_screen.dart';
import 'package:minder/ui/format.dart';
import 'package:minder/ui/calendar_view_bar.dart';
import 'package:minder/ui/calendar_week_view.dart';
import 'package:minder/ui/tokens.dart';

import 'calendar_fakes.dart';

CalendarController thursday(FakeItems repo) =>
    CalendarController(repo, now: () => DateTime(2026, 11, 26, 10));

Future<CalendarController> showCalendar(
  WidgetTester tester,
  FakeItems repo, {
  CalendarView view = CalendarView.month,
  Size size = const Size(412, 892),

  /// False when motion is on: the orbital artwork never settles.
  bool settle = true,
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
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
  addTearDown(c.dispose);
  return c;
}

Item timed(String id, String title, String start, [String? end]) =>
    itemFromJson({
      'id': id,
      'title': title,
      'status': 'open',
      'start_at': start,
      'end_at': ?end,
    });

Item allDay(String id, String title, String date) => itemFromJson({
  'id': id,
  'title': title,
  'status': 'open',
  'start_date': date,
});

Rect canvas(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey('time-grid-canvas')));

Rect block(WidgetTester tester, String id) =>
    tester.getRect(find.byKey(ValueKey('block-$id')));

double gridOffset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const ValueKey('time-grid')),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position
    .pixels;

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

  test('a time range reads a duration like an end time', () {
    final byDuration = itemFromJson({
      'id': 'd',
      'title': 'Call',
      'status': 'open',
      'start_at': utc(2026, 11, 26, 9),
      'duration_minutes': 30,
    });
    final byEnd = timed(
      'e',
      'Call',
      utc(2026, 11, 26, 9),
      utc(2026, 11, 26, 9, 30),
    );
    expect(timeRange(byDuration), timeRange(byEnd));
  });

  testWidgets('an agenda card reads a duration like an end time', (
    tester,
  ) async {
    final repo = FakeItems()
      ..items = [
        itemFromJson({
          'id': 'd',
          'title': 'Call',
          'status': 'open',
          'start_at': utc(2026, 11, 26, 9),
          'duration_minutes': 30,
        }),
        timed('e', 'Call', utc(2026, 11, 26, 9), utc(2026, 11, 26, 9, 30)),
      ];
    await showCalendar(tester, repo);
    List<String> texts(String id) => [
      for (final e
          in find
              .descendant(
                of: find.byKey(ValueKey('card-$id')),
                matching: find.byType(Text),
              )
              .evaluate())
        (e.widget as Text).data ?? '',
    ];
    expect(texts('d'), texts('e'));
    expect(texts('d'), containsAll(['09:00–09:30', '30 min']));
    for (final id in ['d', 'e']) {
      await tester.ensureVisible(find.byKey(ValueKey('card-$id')));
      await tester.tap(find.byKey(ValueKey('card-$id')));
      await tester.pumpAndSettle();
    }
    expect(texts('d'), texts('e'));
    expect(texts('d'), containsAll(['Ends', 'Duration']));
  });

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
        isSemantics(isButton: true, isSelected: true, label: 'Month'),
      );
      expect(
        tester.getSemantics(find.text('Week')),
        isSemantics(isButton: true, isSelected: false, label: 'Week'),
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
    test('opening the page again forgets the way back to the week', () async {
      final c = thursday(FakeItems());
      await c.setView(CalendarView.week);
      await c.openDay(DateTime(2026, 11, 27));
      await c.openPage();
      expect(
        (c.view, c.selected, c.returnsToWeek),
        (CalendarView.day, DateTime(2026, 11, 26), false),
      );
    });

    test('a load fetches the current, previous and next periods', () async {
      final repo = FakeItems()
        ..items = [
          timed('m', 'Monday', utc(2026, 11, 30, 9), utc(2026, 11, 30, 10)),
        ];
      final c = thursday(repo);
      await c.setView(CalendarView.week);
      expect(repo.requests.sublist(repo.requests.length - 3), [
        (DateTime(2026, 11, 23), DateTime(2026, 11, 30)),
        (DateTime(2026, 11, 16), DateTime(2026, 11, 23)),
        (DateTime(2026, 11, 30), DateTime(2026, 12, 7)),
      ]);
      expect(c.items.map((i) => i.id), ['m']);
      expect(c.anchor, DateTime(2026, 11, 26));
      await c.showPeriod(DateTime(2026, 12, 3));
      expect(
        (c.selected, repo.current),
        (
          DateTime(2026, 12, 3),
          (DateTime(2026, 11, 30), DateTime(2026, 12, 7)),
        ),
      );
    });

    test('week view loads Monday to Monday and steps seven days', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      await c.setView(CalendarView.week);
      expect(repo.current, (DateTime(2026, 11, 23), DateTime(2026, 11, 30)));
      expect(c.periodDays.first, DateTime(2026, 11, 23));
      expect(c.periodDays, hasLength(7));
      await c.next();
      expect(c.selected, DateTime(2026, 12, 3));
      expect(repo.current, (DateTime(2026, 11, 30), DateTime(2026, 12, 7)));
      await c.previous();
      expect(c.selected, DateTime(2026, 11, 26));
    });

    test('day view loads one day and steps one day', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      await c.setView(CalendarView.day);
      expect(repo.current, (DateTime(2026, 11, 26), DateTime(2026, 11, 27)));
      expect(c.periodDays, [DateTime(2026, 11, 26)]);
      await c.previous();
      expect(c.selected, DateTime(2026, 11, 25));
      expect(repo.current, (DateTime(2026, 11, 25), DateTime(2026, 11, 26)));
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
      expect(repo.current, (DateTime(2026, 10, 26), DateTime(2026, 12, 7)));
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
      expect(repo.current, (DateTime(2026, 11, 23), DateTime(2026, 11, 30)));
    });

    test('openDay selects the day and shows the day view', () async {
      final repo = FakeItems();
      final c = thursday(repo);
      await c.setView(CalendarView.week);
      await c.openDay(DateTime(2026, 11, 24));
      expect((c.view, c.selected), (CalendarView.day, DateTime(2026, 11, 24)));
      expect(repo.current, (DateTime(2026, 11, 24), DateTime(2026, 11, 25)));
    });

    test('a superseded week load is ignored', () async {
      final repo = PendingItems();
      final pending = CalendarController(
        repo,
        now: () => DateTime(2026, 11, 26, 10),
      );
      final month = pending.load();
      final week = pending.setView(CalendarView.week);
      repo.completeLoad(1, [
        item('w', 'Week item', start: utc(2026, 11, 24, 9)),
      ]);
      await week;
      repo.completeLoad(0, [
        item('m', 'Month item', start: utc(2026, 11, 2, 9)),
      ]);
      await month;
      expect(pending.items.map((i) => i.title), ['Week item']);
      expect(pending.loading, isFalse);
      pending.dispose();
    });
  });

  group('Day view', () {
    testWidgets('a loaded empty day keeps its text while the next loads', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = PendingItems();
      final pending = CalendarController(
        repo,
        now: () => DateTime(2026, 11, 26, 10),
      );
      addTearDown(pending.dispose);
      final first = pending.setView(CalendarView.day);
      repo.completeLoad(0, []);
      await first;
      await tester.pumpWidget(
        MaterialApp(
          theme: Tokens.theme,
          home: CalendarScreen(controller: pending),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nothing planned.'), findsOneWidget);
      unawaited(pending.next());
      await tester.pumpAndSettle();
      expect(pending.loading, isTrue);
      expect(find.text('Nothing planned.'), findsOneWidget);
      unawaited(pending.next());
      await tester.pumpAndSettle();
      expect(find.text('Nothing planned.'), findsNothing);
    });

    testWidgets('a day block starts at its minute and lasts its length', (
      tester,
    ) async {
      await showCalendar(
        tester,
        FakeItems()
          ..items = [
            timed(
              'dentist',
              'Dentist',
              utc(2026, 11, 26, 9),
              utc(2026, 11, 26, 9, 30),
            ),
            timed(
              'review',
              'Team review',
              utc(2026, 11, 26, 10),
              utc(2026, 11, 26, 11, 30),
            ),
          ],
        view: CalendarView.day,
      );
      expect(block(tester, 'dentist').top - canvas(tester).top, 8 + 540);
      expect(block(tester, 'dentist').height, 30);
      expect(block(tester, 'review').top - canvas(tester).top, 8 + 600);
      expect(block(tester, 'review').height, 90);
    });

    testWidgets('a short block shows whole lines only', (tester) async {
      await showCalendar(
        tester,
        FakeItems()
          ..items = [
            timed(
              'dentist',
              'Dentist',
              utc(2026, 11, 26, 9),
              utc(2026, 11, 26, 9, 30),
            ),
          ],
        view: CalendarView.day,
      );
      final lines = tester.getRect(find.byKey(const ValueKey('lines-dentist')));
      expect(lines.height, closeTo(12 * 1.4, .01));
    });

    testWidgets('overlapping blocks sit side by side', (tester) async {
      await showCalendar(
        tester,
        FakeItems()
          ..items = [
            timed(
              'dentist',
              'Dentist',
              utc(2026, 11, 26, 9),
              utc(2026, 11, 26, 9, 30),
            ),
            timed('call', 'Call the bank', utc(2026, 11, 26, 9, 15)),
          ],
        view: CalendarView.day,
      );
      final dentist = block(tester, 'dentist'), call = block(tester, 'call');
      expect(dentist.width, closeTo(call.width, 0.01));
      expect(call.left, greaterThanOrEqualTo(dentist.right));
      expect(find.text('09:15'), findsOneWidget);
    });

    testWidgets('a deadline block says Due', (tester) async {
      await showCalendar(
        tester,
        FakeItems()
          ..items = [item('rent', 'Pay rent', due: utc(2026, 11, 26, 17))],
        view: CalendarView.day,
      );
      expect(find.text('Due 17:00'), findsOneWidget);
      expect(find.bySemanticsLabel('Due 17:00, Pay rent'), findsOneWidget);
      expect(block(tester, 'rent').top - canvas(tester).top, 8 + 1020);
    });

    testWidgets('all-day items sit above the grid and open the sheet', (
      tester,
    ) async {
      await showCalendar(
        tester,
        FakeItems()..items = [allDay('trip', 'Trip', '2026-11-26')],
        view: CalendarView.day,
      );
      final bar = find.bySemanticsLabel('All day, Trip');
      expect(bar, findsOneWidget);
      expect(tester.getSize(bar).height, greaterThanOrEqualTo(44));
      expect(
        tester.getRect(bar).bottom,
        lessThanOrEqualTo(canvas(tester).top + gridOffset(tester)),
      );
      await tester.tap(bar);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('item-sheet')), findsOneWidget);
      expect(find.text('All day'), findsOneWidget);
    });

    testWidgets('the day opens at the first item when it is not today', (
      tester,
    ) async {
      final c = await showCalendar(
        tester,
        FakeItems()
          ..items = [
            timed(
              'dentist',
              'Dentist',
              utc(2026, 11, 25, 9),
              utc(2026, 11, 25, 9, 30),
            ),
          ],
        view: CalendarView.day,
      );
      await c.previous();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(c.selected, DateTime(2026, 11, 25));
      expect(gridOffset(tester), 510);
    });

    testWidgets('today opens an hour before now and shows the now line', (
      tester,
    ) async {
      final c = await showCalendar(tester, FakeItems(), view: CalendarView.day);
      expect(gridOffset(tester), 540);
      final line = tester.getRect(find.byKey(const ValueKey('now-line')));
      expect(line.top - canvas(tester).top, 8 + 600);
      await c.next();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('now-line')), findsNothing);
    });

    testWidgets('tapping a block opens its card, expanded', (tester) async {
      await showCalendar(
        tester,
        FakeItems()
          ..items = [
            timed(
              'dentist',
              'Dentist',
              utc(2026, 11, 26, 10, 30),
              utc(2026, 11, 26, 11),
            ),
          ],
        view: CalendarView.day,
      );
      expect(find.bySemanticsLabel('10:30–11:00, Dentist'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('block-dentist')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('item-sheet')), findsOneWidget);
      expect(find.text('Hide details'), findsOneWidget);
    });

    testWidgets('the open sheet shows the newest copy of its item', (
      tester,
    ) async {
      final repo = FakeItems()
        ..items = [
          itemFromJson({
            'id': 'd',
            'title': 'Dentist',
            'status': 'open',
            'start_at': utc(2026, 11, 26, 10, 30),
            'color': 'blue',
          }),
        ];
      final c = await showCalendar(tester, repo, view: CalendarView.day);
      await tester.tap(find.byKey(const ValueKey('block-d')));
      await tester.pumpAndSettle();
      expect(find.text('Blue'), findsOneWidget);
      repo.items = [
        itemFromJson({
          'id': 'd',
          'title': 'Dentist',
          'status': 'open',
          'start_at': utc(2026, 11, 26, 10, 30),
          'color': 'amber',
        }),
      ];
      await c.load();
      await tester.pumpAndSettle();
      expect(find.text('Amber'), findsOneWidget);
    });

    testWidgets('deleting from the sheet closes it', (tester) async {
      await showCalendar(
        tester,
        FakeItems()..items = [timed('d', 'Dentist', utc(2026, 11, 26, 10, 30))],
        view: CalendarView.day,
      );
      await tester.tap(find.byKey(const ValueKey('block-d')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('item-sheet')),
          matching: find.byTooltip('Delete'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('item-sheet')), findsNothing);
      expect(find.byKey(const ValueKey('block-d')), findsNothing);
    });

    testWidgets('an empty day says Nothing planned.', (tester) async {
      await showCalendar(tester, FakeItems(), view: CalendarView.day);
      expect(find.text('Nothing planned.'), findsOneWidget);
    });

    testWidgets('matches the day golden', (tester) async {
      await showCalendar(
        tester,
        FakeItems()
          ..items = [
            allDay('trip', 'Trip to Ghent', '2026-11-26'),
            timed(
              'dentist',
              'Dentist',
              utc(2026, 11, 26, 9),
              utc(2026, 11, 26, 9, 30),
            ),
            timed('call', 'Call the bank', utc(2026, 11, 26, 9, 15)),
            timed(
              'review',
              'Team review',
              utc(2026, 11, 26, 10),
              utc(2026, 11, 26, 11, 30),
            ),
            item('rent', 'Pay rent', due: utc(2026, 11, 26, 13)),
          ],
        view: CalendarView.day,
      );
      await expectLater(
        find.byType(CalendarScreen),
        matchesGoldenFile('goldens/calendar-day.png'),
      );
    });
  });

  group('Week view', () {
    List<Item> week() => [
      timed(
        'lunch',
        'Lunch',
        utc(2026, 11, 24, 12, 30),
        utc(2026, 11, 24, 13, 30),
      ),
      timed(
        'dentist',
        'Dentist',
        utc(2026, 11, 26, 9),
        utc(2026, 11, 26, 9, 30),
      ),
      timed('call', 'Call the bank', utc(2026, 11, 26, 9, 15)),
      itemFromJson({
        'id': 'trip',
        'title': 'Trip',
        'status': 'open',
        'start_date': '2026-11-21',
        'end_date': '2026-11-24',
        'date_end': 'inclusive',
      }),
    ];

    testWidgets('shows Monday to Sunday with today and the selection', (
      tester,
    ) async {
      await showCalendar(tester, FakeItems(), view: CalendarView.week);
      for (final label in ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN']) {
        expect(find.text(label), findsOneWidget);
      }
      for (var d = 23; d <= 29; d++) {
        expect(find.text('$d'), findsOneWidget);
      }
      final frame = tester.getRect(
        find.byKey(const ValueKey('week-selection')),
      );
      expect(frame.size, const Size(44, 44));
      expect(frame.center.dx, closeTo(tester.getCenter(find.text('26')).dx, 1));
      final today = tester.widget<Text>(find.text('26'));
      expect(today.style!.decoration, TextDecoration.underline);
    });

    testWidgets('blocks wrap their title and a tap opens their day', (
      tester,
    ) async {
      final c = await showCalendar(
        tester,
        FakeItems()..items = week(),
        view: CalendarView.week,
      );
      final title = tester.widget<Text>(find.text('Dentist'));
      expect((title.maxLines, title.softWrap), (null, true));
      await tester.tap(find.byKey(const ValueKey('block-dentist')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('item-sheet')), findsNothing);
      expect((c.view, c.selected), (CalendarView.day, DateTime(2026, 11, 26)));
    });

    testWidgets('a day column is one button that opens the day', (
      tester,
    ) async {
      final c = await showCalendar(
        tester,
        FakeItems()..items = week(),
        view: CalendarView.week,
      );
      final column = find.bySemanticsLabel(
        'Tuesday 24 Nov, 2 items, Lunch, Trip',
      );
      expect(column, findsOneWidget);
      await tester.tap(column);
      await tester.pumpAndSettle();
      expect((c.view, c.selected), (CalendarView.day, DateTime(2026, 11, 24)));
    });

    testWidgets('a day header opens the day', (tester) async {
      final c = await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
      );
      await tester.tap(find.text('27'));
      await tester.pumpAndSettle();
      expect((c.view, c.selected), (CalendarView.day, DateTime(2026, 11, 27)));
    });

    testWidgets('Back from a day opened in the week returns to the week', (
      tester,
    ) async {
      final c = await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
      );
      await tester.tap(find.text('27'));
      await tester.pumpAndSettle();
      await c.next();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect((c.view, c.selected), (CalendarView.week, DateTime(2026, 11, 28)));
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(c.returnsToWeek, isFalse);
    });

    testWidgets('Back to the week keeps the week where it was scrolled', (
      tester,
    ) async {
      await showCalendar(tester, FakeItems(), view: CalendarView.week);
      await tester.drag(
        find.byKey(const ValueKey('time-grid')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      final before = gridOffset(tester);
      await tester.tap(find.text('27'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(gridOffset(tester), before);
    });

    testWidgets('a day opened from a scrolled week opens at its own hours', (
      tester,
    ) async {
      await showCalendar(tester, FakeItems(), view: CalendarView.week);
      await tester.drag(
        find.byKey(const ValueKey('time-grid')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('27'));
      await tester.pumpAndSettle();
      expect(gridOffset(tester), 8 * 60);
    });

    testWidgets('Back from a day chosen in the view row leaves the calendar', (
      tester,
    ) async {
      final c = await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
      );
      await tester.tap(find.text('27'));
      await tester.pumpAndSettle();
      await c.setView(CalendarView.day);
      expect(c.returnsToWeek, isFalse);
    });

    testWidgets('all-day bars continue past the start of the week', (
      tester,
    ) async {
      await showCalendar(
        tester,
        FakeItems()..items = week(),
        view: CalendarView.week,
      );
      final bar = tester.getRect(find.byKey(const ValueKey('allday-trip')));
      final monday = tester.getRect(
        find.byKey(const ValueKey('week-day-2026-11-23')),
      );
      final tuesday = tester.getRect(
        find.byKey(const ValueKey('week-day-2026-11-24')),
      );
      expect(bar.left, closeTo(monday.left + 1, 1));
      expect(bar.right, closeTo(tuesday.right - 1, 1));
      expect(bar.height, closeTo(12 * 1.4 + 4, .01));
      expect(find.text('Trip'), findsOneWidget);
    });

    testWidgets('seven columns keep 44 px at 360 px wide', (tester) async {
      await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
        size: const Size(360, 780),
      );
      for (var d = 23; d <= 29; d++) {
        final target = tester.getRect(
          find.byKey(ValueKey('week-day-2026-11-$d')),
        );
        expect(target.width, greaterThanOrEqualTo(44));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('matches the week golden', (tester) async {
      await showCalendar(
        tester,
        FakeItems()..items = week(),
        view: CalendarView.week,
      );
      await expectLater(
        find.byType(CalendarScreen),
        matchesGoldenFile('goldens/calendar-week.png'),
      );
    });
  });

  testWidgets('no view cuts a title with an ellipsis', (tester) async {
    const long = 'Collect the renovation permit from the city office';
    final repo = FakeItems()
      ..items = [
        timed('t', long, utc(2026, 11, 26, 9), utc(2026, 11, 26, 11)),
        allDay('a', long, '2026-11-26'),
      ];
    final c = await showCalendar(tester, repo, size: const Size(360, 892));
    final ellipsis = find.byWidgetPredicate(
      (w) => w is Text && w.overflow == TextOverflow.ellipsis,
    );
    for (final view in CalendarView.values) {
      await c.setView(view);
      await tester.pumpAndSettle();
      expect(ellipsis, findsNothing, reason: view.name);
    }
  });

  testWidgets('enlarged text keeps hour labels on one line', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await showCalendar(tester, FakeItems(), view: CalendarView.week);
    final label = tester.renderObject<RenderParagraph>(find.text('10:00'));
    final oneLine = label.getMinIntrinsicHeight(double.infinity);
    expect(label.textSize.height, oneLine);
    expect(
      label.getMaxIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(label.size.width),
    );
    final column = tester.getRect(
      find.byKey(const ValueKey('week-day-2026-11-23')),
    );
    expect(
      column.left,
      closeTo(tester.getRect(find.text('MON')).center.dx - column.width / 2, 1),
    );
  });

  group('Swipe', () {
    testWidgets('a left swipe on the month grid shows the next month', (
      tester,
    ) async {
      final c = await showCalendar(tester, FakeItems());
      await tester.fling(
        find.byKey(const ValueKey('day-2026-11-12')),
        const Offset(-200, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(c.month, DateTime(2026, 12));
      expect(find.byKey(const ValueKey('day-2026-12-10')), findsOneWidget);
    });

    testWidgets('a right swipe on the week shows the previous week', (
      tester,
    ) async {
      final c = await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
      );
      await tester.fling(
        find.byKey(const ValueKey('time-grid')),
        const Offset(200, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(c.selected, DateTime(2026, 11, 19));
      expect(find.text('16–22 Nov'), findsOneWidget);
    });

    testWidgets('a short slow drag does nothing', (tester) async {
      final c = await showCalendar(tester, FakeItems(), view: CalendarView.day);
      await tester.timedDrag(
        find.byKey(const ValueKey('time-grid')),
        const Offset(-40, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(c.selected, DateTime(2026, 11, 26));
    });

    testWidgets('a mouse drag pages as a finger does', (tester) async {
      final c = await showCalendar(tester, FakeItems(), view: CalendarView.day);
      final grid = tester.getCenter(find.byKey(const ValueKey('time-grid')));
      final mouse = await tester.startGesture(
        grid,
        kind: PointerDeviceKind.mouse,
      );
      for (var i = 0; i < 10; i++) {
        await mouse.moveBy(const Offset(-25, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await mouse.up();
      await tester.pumpAndSettle();
      expect(c.selected, DateTime(2026, 11, 27));
    });

    testWidgets('a vertical drag scrolls and keeps the period', (tester) async {
      final c = await showCalendar(tester, FakeItems(), view: CalendarView.day);
      final before = gridOffset(tester);
      await tester.drag(
        find.byKey(const ValueKey('time-grid')),
        const Offset(30, -300),
      );
      await tester.pumpAndSettle();
      expect(c.selected, DateTime(2026, 11, 26));
      expect(gridOffset(tester), greaterThan(before));
    });

    testWidgets('a swipe on the month agenda does nothing', (tester) async {
      final c = await showCalendar(tester, FakeItems());
      await tester.ensureVisible(find.text('Nothing planned.'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Nothing planned.'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(c.month, DateTime(2026, 11));
    });

    testWidgets('swiping the day keeps the same hours in view', (tester) async {
      final c = await showCalendar(tester, FakeItems(), view: CalendarView.day);
      await tester.drag(
        find.byKey(const ValueKey('time-grid')),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      final before = gridOffset(tester);
      await tester.fling(
        find.byKey(const ValueKey('time-grid')),
        const Offset(-200, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(c.selected, DateTime(2026, 11, 27));
      expect(gridOffset(tester), before);
    });

    testWidgets('a drag moves the month under the finger beside the next', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      final c = await showCalendar(tester, FakeItems(), settle: false);
      final start = tester.getRect(find.byType(CalendarMonthGrid));
      final drag = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('day-2026-11-12'))),
      );
      for (var i = 0; i < 10; i++) {
        await drag.moveBy(const Offset(-15, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final [november, december] = [
        for (final e in find.byType(CalendarMonthGrid).evaluate())
          tester.getRect(find.byWidget(e.widget)),
      ];
      expect(start.left - november.left, inInclusiveRange(100, 150));
      expect(december.left, closeTo(november.right, 1));
      expect(c.month, DateTime(2026, 11));
      // A pause before lifting the finger leaves no fling speed.
      await tester.pump(const Duration(milliseconds: 300));
      await drag.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(c.month, DateTime(2026, 11));
      expect(tester.getRect(find.byType(CalendarMonthGrid).first), start);
    });

    testWidgets('the next week shows its items while the drag is under way', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      final repo = FakeItems()
        ..items = [
          timed('gym', 'Gym', utc(2026, 12, 1, 9), utc(2026, 12, 1, 10)),
        ];
      await showCalendar(tester, repo, view: CalendarView.week, settle: false);
      final drag = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('time-grid')).first),
      );
      for (var i = 0; i < 6; i++) {
        await drag.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byKey(const ValueKey('block-gym')), findsOneWidget);
      await drag.up();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('every week page opens at the same hours', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
        settle: false,
      );
      await tester.drag(
        find.byKey(const ValueKey('time-grid')),
        const Offset(0, -300),
      );
      await tester.pump(const Duration(seconds: 1));
      final drag = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('time-grid'))),
      );
      for (var i = 0; i < 6; i++) {
        await drag.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final offsets = [
        for (final e
            in find
                .descendant(
                  of: find.byKey(const ValueKey('time-grid')),
                  matching: find.byType(Scrollable),
                )
                .evaluate())
          (e as StatefulElement).state is ScrollableState
              ? ((e).state as ScrollableState).position.pixels
              : null,
      ];
      expect(offsets, hasLength(2));
      expect(offsets.toSet(), hasLength(1));
      await drag.up();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('while dragging, the month height blends between both months', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      final repo = FakeItems()
        ..items = [
          for (final id in ['a', 'b', 'c'])
            allDay(id, 'Trip $id', '2026-11-03'),
        ];
      final c = await showCalendar(tester, repo, settle: false);
      double height() =>
          tester.getSize(find.byKey(const ValueKey('period-pager'))).height;
      final november = height();
      final drag = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('day-2026-11-12'))),
      );
      for (var i = 0; i < 10; i++) {
        await drag.moveBy(const Offset(-15, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final midway = height();
      await tester.pump(const Duration(milliseconds: 300));
      await drag.up();
      await tester.pump(const Duration(seconds: 1));
      await c.next();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final december = height();
      expect(december, lessThan(november));
      expect(midway, lessThan(november));
      expect(midway, greaterThan(december));
    });

    testWidgets('the arrows slide the pager to the next week', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      final c = await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
        settle: false,
      );
      await tester.tap(find.byTooltip('Next week'));
      // The tap's frame starts the slide; its clock runs from the next frame.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CalendarWeekView), findsNWidgets(2));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CalendarWeekView), findsOneWidget);
      expect(c.selected, DateTime(2026, 12, 3));
      expect(find.text('30 Nov – 6 Dec'), findsOneWidget);
    });

    testWidgets('an arrow keeps the weekday the owner selected', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      final c = await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
        settle: false,
      );
      c.select(DateTime(2026, 11, 23));
      await tester.tap(find.byTooltip('Next week'));
      await tester.pump(const Duration(seconds: 1));
      expect(c.selected, DateTime(2026, 11, 30));
      await tester.tap(find.text('Today'));
      await tester.pump(const Duration(seconds: 1));
      expect(c.selected, DateTime(2026, 11, 26));
    });

    testWidgets('a day opened from the week zooms in, Back zooms out', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      await showCalendar(
        tester,
        FakeItems(),
        view: CalendarView.week,
        settle: false,
      );
      double scaleOf(Type view) => tester
          .widget<ScaleTransition>(
            find
                .ancestor(
                  of: find.byType(view),
                  matching: find.byType(ScaleTransition),
                )
                .first,
          )
          .scale
          .value;

      await tester.tap(find.text('27'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scaleOf(CalendarDayView), inExclusiveRange(.85, 1));
      expect(scaleOf(CalendarWeekView), inExclusiveRange(1, 1.15));
      await tester.pump(const Duration(seconds: 1));

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scaleOf(CalendarWeekView), inExclusiveRange(1, 1.15));
      expect(scaleOf(CalendarDayView), inExclusiveRange(.85, 1));
    });

    testWidgets('with reduced motion the arrows change the month at once', (
      tester,
    ) async {
      await showCalendar(tester, FakeItems());
      await tester.tap(find.byTooltip('Next month'));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('day-2026-11-12')), findsNothing);
      expect(find.byKey(const ValueKey('day-2026-12-10')), findsOneWidget);
    });
  });
}
