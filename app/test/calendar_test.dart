import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minder/application/calendar_controller.dart';
import 'package:minder/data/wire.dart';
import 'package:minder/domain/failure.dart';
import 'package:minder/domain/item.dart';
import 'package:minder/domain/links.dart';
import 'package:minder/ui/calendar_screen.dart';
import 'package:minder/ui/chat_markdown.dart';
import 'package:minder/ui/tokens.dart';

import 'calendar_fakes.dart';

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

  test('an item keeps its notes, kind and reminders', () {
    final full = itemFromJson({
      'id': 'a',
      'title': 'Dentist',
      'status': 'open',
      'kind': 'event',
      'notes': '- Bring ID\n- Call 020-1234567',
      'reminder_offsets_minutes': [1440, 60],
    });
    expect(full.kind, ItemKind.event);
    expect(full.notes, '- Bring ID\n- Call 020-1234567');
    expect(full.reminderOffsets, [1440, 60]);
    final bare = itemFromJson({'id': 'b', 'title': 'x', 'status': 'open'});
    expect(bare.kind, isNull);
    expect(bare.notes, '');
    expect(bare.reminderOffsets, isEmpty);
  });

  test('load asks for six weeks from the Monday before the month', () async {
    final repo = FakeItems();
    final c = controller(repo);
    await c.load();
    expect(c.gridStart, DateTime(2026, 10, 26));
    expect(repo.current, (DateTime(2026, 10, 26), DateTime(2026, 12, 7)));
    expect(c.selected, DateTime(2026, 11, 12));
    c.dispose();
  });

  test('items sit on their start day, else their deadline day', () async {
    final repo = FakeItems()
      ..items = [
        item(
          'a',
          'Dentist',
          start: utc(2026, 11, 13, 9),
          due: utc(2026, 11, 30, 9),
        ),
        item('b', 'Taxes', due: utc(2026, 11, 13, 8)),
        item('c', 'Other', due: utc(2026, 11, 20, 8)),
      ];
    final c = controller(repo);
    await c.load();
    c.select(DateTime(2026, 11, 13));
    expect(c.selectedItems.map((i) => i.title), ['Taxes', 'Dentist']);
    expect(c.countOn(DateTime(2026, 11, 20)), 1);
    expect(c.countOn(DateTime(2026, 11, 30)), 0);
    c.dispose();
  });

  test('moving the month reloads and a failure keeps the last items', () async {
    final repo = FakeItems()
      ..items = [item('a', 'Dentist', start: utc(2026, 11, 13, 9))];
    final c = controller(repo);
    await c.load();
    await c.next();
    expect(c.month, DateTime(2026, 12));
    expect(repo.current, (DateTime(2026, 11, 30), DateTime(2027, 1, 11)));
    await c.previous();
    repo.offline = true;
    await c.load();
    expect(c.error, 'Check your connection.');
    expect(c.countOn(DateTime(2026, 11, 13)), 1);
    c.dispose();
  });

  test('a slow earlier month cannot replace the latest month', () async {
    final repo = PendingItems();
    final c = CalendarController(repo, now: () => DateTime(2026, 11, 12));
    final november = c.load();
    final december = c.next();
    repo.completeLoad(1, [item('dec', 'December', start: utc(2026, 12, 13))]);
    await december;
    repo.completeLoad(0, [item('nov', 'November', start: utc(2026, 11, 13))]);
    await november;
    expect(c.month, DateTime(2026, 12));
    expect(c.itemsOn(DateTime(2026, 12, 13)).map((i) => i.id), ['dec']);
    expect(c.loading, false);
    c.dispose();
  });

  test('an earlier failure cannot end a newer load or set its error', () async {
    final repo = PendingItems();
    final c = CalendarController(repo);
    final first = c.load();
    final latest = c.next();
    repo.failLoad(0, const RepositoryFailure('Old failure'));
    await first;
    expect(c.loading, true);
    expect(c.error, isNull);
    repo.completeLoad(1, []);
    await latest;
    expect(c.loading, false);
    expect(c.error, isNull);
    c.dispose();
  });

  for (final width in [320.0, 360.0]) {
    testWidgets(
      'a ${width.toInt()} px calendar scrolls its agenda without clipping enlarged text',
      (tester) async {
        tester.view.physicalSize = Size(width, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final repo = FakeItems()
          ..items = [
            item(
              'long',
              'Dentist appointment with Dr Smit',
              start: utc(2026, 11, 12, 9),
              location: 'Damrak 1, Amsterdam',
            ),
          ];
        final c = controller(repo);
        await c.load();
        await tester.pumpWidget(
          MaterialApp(
            theme: Tokens.theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child!,
            ),
            home: CalendarScreen(controller: c),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final dayTarget = tester.getRect(
          find.byKey(const ValueKey('day-2026-11-12')),
        );
        expect(dayTarget.width, greaterThanOrEqualTo(44));
        await tester.ensureVisible(
          find.text('Dentist appointment with Dr Smit').last,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final title = tester.getRect(
          find.text('Dentist appointment with Dr Smit').last,
        );
        expect(title.left, greaterThanOrEqualTo(0));
        expect(title.right, lessThanOrEqualTo(width));
        expect(title.top, greaterThanOrEqualTo(0));
        expect(title.bottom, lessThanOrEqualTo(640));
        await tester.ensureVisible(
          find.widgetWithText(OutlinedButton, 'Today'),
        );
        await tester.tap(find.widgetWithText(OutlinedButton, 'Today'));
        await tester.pumpAndSettle();
        expect(c.selected, DateTime(2026, 11, 12));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        c.dispose();
      },
    );
  }

  testWidgets('a dated task that is in progress says so on its card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeItems()
      ..items = [
        item(
          'a',
          'Renew passport',
          due: utc(2026, 11, 13, 17),
          status: 'in_progress',
        ),
        item('b', 'Taxes', due: utc(2026, 11, 13, 18)),
      ];
    final c = controller(repo);
    await c.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: Tokens.theme,
        home: CalendarScreen(controller: c),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('day-2026-11-13')));
    await tester.pumpAndSettle();
    expect(find.text('In progress'), findsOneWidget);
  });

  testWidgets('screen shows the month, markers and the day agenda', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeItems()
      ..items = [
        item(
          'a',
          'Dentist',
          start: utc(2026, 11, 13, 9),
          duration: 30,
          priority: 2,
          location: 'Damrak 1',
        ),
        item('b', 'Taxes', due: utc(2026, 11, 13, 17)),
        item('c', 'Old task', due: utc(2026, 11, 13, 12), status: 'done'),
      ];
    final c = controller(repo);
    await c.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: Tokens.theme,
        home: CalendarScreen(controller: c),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('November'), findsOneWidget);
    expect(find.text('Nothing planned.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('day-2026-11-13')));
    await tester.pumpAndSettle();
    expect(find.text('Dentist'), findsNWidgets(2));
    expect(find.text('09:00–09:30'), findsOneWidget);
    expect(find.text('30 min'), findsOneWidget);
    expect(find.text('P2'), findsOneWidget);
    expect(find.text('Damrak 1'), findsOneWidget);
    expect(find.text('Due 17:00'), findsOneWidget);
    await expectLater(
      find.byType(CalendarScreen),
      matchesGoldenFile('goldens/calendar.png'),
    );
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('December'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  group('Delete', () {
    Future<(FakeItems, CalendarController)> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = FakeItems()
        ..items = [item('a', 'Dentist', start: utc(2026, 11, 12, 9))];
      final c = controller(repo);
      await c.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: Tokens.theme,
          home: CalendarScreen(controller: c),
        ),
      );
      await tester.pumpAndSettle();
      return (repo, c);
    }

    testWidgets('has a 44 px target on each agenda card', (tester) async {
      final (_, c) = await open(tester);
      expect(tester.getSize(find.byTooltip('Delete')).height, 44);
      expect(tester.getSize(find.byTooltip('Delete')).width, 44);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });

    testWidgets('shows what goes, then removes the item on confirm', (
      tester,
    ) async {
      final (repo, c) = await open(tester);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this item and its data.'), findsOneWidget);
      expect(find.text('Deleted'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(repo.confirmed, ['c-a']);
      expect(find.text('Dentist'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });

    testWidgets('leaves no pending preview when the dialog closes any way', (
      tester,
    ) async {
      final (repo, c) = await open(tester);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Delete item'), findsNothing);
      expect(repo.discarded, ['c-a']);
      expect(repo.confirmed, isEmpty);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });

    testWidgets('keeps the item when the owner backs out', (tester) async {
      final (repo, c) = await open(tester);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      expect(repo.discarded, ['c-a']);
      expect(repo.confirmed, isEmpty);
      expect(find.text('Dentist'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });
  });

  group('Item details', () {
    Future<(FakeLauncher, CalendarController)> show(
      WidgetTester tester,
      Item shown,
    ) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final launcher = FakeLauncher();
      final c = controller(FakeItems()..items = [shown]);
      await c.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: Tokens.theme,
          home: CalendarScreen(controller: c, linkLauncher: launcher),
        ),
      );
      await tester.pumpAndSettle();
      return (launcher, c);
    }

    Future<void> finish(WidgetTester tester, CalendarController c) async {
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    }

    testWidgets(
      'tapping the card expands it and enlarged details scroll on a narrow phone',
      (tester) async {
        final (_, c) = await show(
          tester,
          appointment(
            location: 'Damrak 1, Amsterdam, Netherlands',
            notes: 'Bring ID and booking ABC123456789',
            offsets: [60],
          ),
        );
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(
          MaterialApp(
            theme: Tokens.theme,
            home: MediaQuery(
              data: const MediaQueryData(
                textScaler: TextScaler.linear(1.4),
                disableAnimations: true,
              ),
              child: CalendarScreen(
                controller: c,
                linkLauncher: FakeLauncher(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Dentist').last);
        await tester.tap(find.text('Dentist').last);
        await tester.pumpAndSettle();
        expect(find.text('Notes'), findsOneWidget);
        await tester.ensureVisible(find.text('1 hour before, at start'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await finish(tester, c);
      },
    );

    testWidgets('a timezone without an end does not invent an Ends row', (
      tester,
    ) async {
      final (_, c) = await show(
        tester,
        Item(
          id: 'a',
          title: 'Dentist',
          status: ItemStatus.open,
          startAt: DateTime(2026, 11, 12, 9),
          startTimezone: 'Europe/Amsterdam',
          endTimezone: 'Europe/Amsterdam',
        ),
      );
      await tester.ensureVisible(find.text('Details'));
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Starts'), findsOneWidget);
      expect(find.text('Ends'), findsNothing);
      await finish(tester, c);
    });

    testWidgets('an appointment in one zone does not say Departs or Arrives', (
      tester,
    ) async {
      final (_, c) = await show(tester, appointment());
      expect(find.textContaining('Departs'), findsNothing);
      expect(find.textContaining('Arrives'), findsNothing);
      await finish(tester, c);
    });

    testWidgets('a trip across zones says Departs and Arrives', (tester) async {
      final (_, c) = await show(
        tester,
        appointment(endZone: 'America/New_York'),
      );
      expect(
        find.text('Departs 2026-11-12 09:00 Europe/Amsterdam'),
        findsOneWidget,
      );
      expect(
        find.text('Arrives 2026-11-12 09:30 America/New_York'),
        findsOneWidget,
      );
      await finish(tester, c);
    });

    testWidgets('every item offers Details for its colour', (tester) async {
      final (_, c) = await show(
        tester,
        item('t', 'Taxes', due: utc(2026, 11, 12, 17)),
      );
      expect(find.text('Details'), findsOneWidget);
      await finish(tester, c);
    });

    testWidgets('Details shows every row and Hide details hides them', (
      tester,
    ) async {
      final (_, c) = await show(
        tester,
        appointment(
          location: 'Damrak 1',
          notes: '- Bring ID\n- Call 020-1234567',
          offsets: [1440, 60],
        ),
      );
      expect(tester.getSize(find.text('Details')).height, greaterThan(0));
      expect(
        tester.getSize(find.widgetWithText(TextButton, 'Details')).height,
        44,
      );
      await tester.ensureVisible(find.text('Details'));
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      for (final label in [
        'Starts',
        'Ends',
        'Duration',
        'Type',
        'Address',
        'Notes',
        'Reminders',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Event'), findsOneWidget);
      expect(find.text('Bring ID'), findsOneWidget);
      expect(find.text('1 day, 1 hour before, at start'), findsOneWidget);
      tester.view.physicalSize = const Size(412, 1600);
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(CalendarScreen),
        matchesGoldenFile('goldens/calendar-details.png'),
      );

      await tester.ensureVisible(find.text('Hide details'));
      await tester.tap(find.text('Hide details'));
      await tester.pumpAndSettle();
      expect(find.text('Notes'), findsNothing);
      await finish(tester, c);
    });

    testWidgets('an event notifies at its start and a task does not', (
      tester,
    ) async {
      var (_, c) = await show(tester, appointment());
      await tester.ensureVisible(find.text('Details'));
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Reminders'), findsOneWidget);
      expect(find.text('At start'), findsOneWidget);
      await finish(tester, c);

      (_, c) = await show(tester, appointment(kind: 'task'));
      await tester.ensureVisible(find.text('Details'));
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Reminders'), findsNothing);
      expect(find.text('At start'), findsNothing);
      await finish(tester, c);
    });

    testWidgets(
      'address names its destination and opens without losing booking details',
      (tester) async {
        final (launcher, c) = await show(
          tester,
          appointment(
            location: 'Damrak 1',
            notes: '- Booking reference: ABC123456789',
          ),
        );
        final details = find.widgetWithText(TextButton, 'Details');
        await tester.ensureVisible(details);
        await tester.tap(details);
        await tester.pumpAndSettle();
        expect(find.text('Opens Google Maps'), findsOneWidget);
        expect(find.byIcon(Icons.open_in_new), findsOneWidget);
        expect(find.text('Booking reference'), findsOneWidget);
        expect(find.text('ABC123456789'), findsOneWidget);
        await tester.ensureVisible(find.text('Damrak 1'));
        await tester.tap(find.text('Damrak 1'));
        expect(launcher.opened.map((u) => u.toString()), [
          'https://www.google.com/maps/search/?api=1&query=Damrak%201',
        ]);
        expect(find.text('Hide details'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await finish(tester, c);
      },
    );

    testWidgets('structured booking and contact fields have their own rows', (
      tester,
    ) async {
      final (launcher, c) = await show(
        tester,
        itemFromJson({
          'id': 'b',
          'title': 'Dentist',
          'status': 'open',
          'kind': 'event',
          'start_at': '2026-11-12T09:00:00Z',
          'phone': '020-1234567',
          'email': 'desk@example.com',
          'website': 'https://example.com',
          'booking_reference': '00123456789',
          'notes': '- Bring **ID**',
        }),
      );
      await tester.ensureVisible(find.text('Details'));
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      for (final label in ['Phone', 'Email', 'Website', 'Booking reference']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('00123456789'), findsOneWidget);
      expect(find.byType(ChatMarkdown), findsOneWidget);
      expect(find.text('Bring ID', findRichText: true), findsOneWidget);
      await tester.ensureVisible(find.text('020-1234567'));
      await tester.tap(find.text('020-1234567'));
      await tester.pump();
      expect(launcher.opened.single.toString(), 'tel:0201234567');
      await finish(tester, c);
    });

    testWidgets(
      'labelled older notes become contact rows and leave instructions in Notes',
      (tester) async {
        final (_, c) = await show(
          tester,
          appointment(
            notes: '- Phone: 020-1234567\n- Booking reference: 00123456789\n- Bring ID',
          ),
        );
        await tester.ensureVisible(find.text('Details'));
        await tester.tap(find.text('Details'));
        await tester.pumpAndSettle();
        expect(find.text('Phone'), findsOneWidget);
        expect(find.text('Booking reference'), findsOneWidget);
        expect(find.text('020-1234567'), findsOneWidget);
        expect(find.text('00123456789'), findsOneWidget);
        expect(find.text('Phone: 020-1234567'), findsNothing);
        expect(find.text('Booking reference: 00123456789'), findsNothing);
        expect(find.text('Bring ID'), findsOneWidget);
        await finish(tester, c);
      },
    );

    testWidgets('the address opens Google Maps', (tester) async {
      final (launcher, c) = await show(
        tester,
        appointment(location: 'Damrak 1'),
      );
      await tester.ensureVisible(find.text('Details'));
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Damrak 1'));
      await tester.tap(find.text('Damrak 1'));
      await tester.pump();
      expect(launcher.opened, [mapsUri('Damrak 1')]);
      await finish(tester, c);
    });

    testWidgets('a phone number and an email in the notes open their apps', (
      tester,
    ) async {
      final (launcher, c) = await show(
        tester,
        appointment(notes: '- Call 020-1234567\n- Mail info@clinic.nl'),
      );
      await tester.ensureVisible(find.text('Details'));
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('020-1234567'));
      await tester.tap(find.text('020-1234567'));
      await tester.ensureVisible(find.text('Mail info@clinic.nl'));
      await tester.tapOnText(find.textRange.ofSubstring('info@clinic.nl'));
      expect(launcher.opened.map((u) => u.toString()), [
        'tel:0201234567',
        'mailto:info@clinic.nl',
      ]);
      await finish(tester, c);
    });
  });
}
