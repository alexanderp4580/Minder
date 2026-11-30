import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minder/domain/item.dart';
import 'package:minder/application/chat_controller.dart';
import 'package:minder/domain/chat_repository.dart';
import 'package:minder/domain/entry.dart';
import 'package:minder/domain/link_launcher.dart';
import 'package:minder/ui/chat_markdown.dart';
import 'package:minder/ui/preview_rows.dart';
import 'package:minder/ui/entry_view.dart';
import 'package:minder/ui/format.dart';
import 'package:minder/ui/tokens.dart';

class RecordingRepository extends Fake implements ChatRepository {
  final reminderCalls = <List<int>>[];
  @override
  Future<List<Entry>> history(int after) async => [];
  @override
  Stream<Entry> watch(int after) => const Stream.empty();
  @override
  Future<Entry> setChangeReminders(String changeId, List<int> offsets) async {
    reminderCalls.add(offsets);
    return _entry(
      Change(
        id: 'p',
        action: ChangeAction.createItem,
        itemTitle: 'Fitting',
        fields: const [],
        state: ChangeState.pending,
        reminderOffsets: offsets,
        reminderChoices: _choices,
      ),
    );
  }
}

const _choices = [10, 30, 60, 120, 1440, 2880, 4320, 10080];

Entry _entry(Change change) => Entry(
  id: 'entry',
  cursor: 1,
  kind: EntryKind.preview,
  text: 'Review this change.',
  createdAt: DateTime.utc(2026, 11, 13, 9),
  change: change,
);

Change _change(
  List<FieldChange> fields, {
  ChangeState state = ChangeState.pending,
  List<int> offsets = const [],
  List<int> choices = const [],
}) => Change(
  id: 'p',
  action: ChangeAction.createItem,
  itemTitle: 'Fitting',
  fields: fields,
  state: state,
  reminderOffsets: offsets,
  reminderChoices: choices,
);

FieldChange _f(String name, String value, [String old = '']) =>
    FieldChange(name: name, oldValue: old, newValue: value);

Future<RecordingRepository> _show(
  WidgetTester tester,
  Change change, {
  LinkLauncher? launcher,
}) async {
  final repository = RecordingRepository();
  final controller = ChatController(
    repository,
    pollInterval: const Duration(days: 1),
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: Tokens.theme,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SingleChildScrollView(
          child: EntryView(
            entry: _entry(change),
            controller: controller,
            linkLauncher: launcher,
          ),
        ),
      ),
    ),
  );
  return repository;
}

class PreviewLauncher implements LinkLauncher {
  Uri? opened;
  @override
  Future<bool> open(Uri uri) async {
    opened = uri;
    return true;
  }
}

void main() {
  test('task work date and deadline are distinct preview rows', () {
    final rows = previewRows(
      _change([
        _f('kind', 'task'),
        _f('start_at', '2026-11-23T13:00:00+01:00'),
        _f('due_at', '2026-11-26T13:00:00+01:00'),
      ]),
    );
    expect(
      rows.singleWhere((r) => r.label == 'Scheduled').newValue,
      contains('23 Nov'),
    );
    expect(
      rows.singleWhere((r) => r.label == 'Deadline').newValue,
      contains('26 Nov'),
    );
  });
  testWidgets("meeting links open from a pending preview", (tester) async {
    final launcher = PreviewLauncher();
    await _show(
      tester,
      _change([_f("details", "Meeting link: https://teams.example/join")]),
      launcher: launcher,
    );
    await tester.tap(
      find.text("Meeting link: https://teams.example/join", findRichText: true),
    );
    await tester.pump();
    expect(launcher.opened, Uri.parse("https://teams.example/join"));
  });
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final name in ['Michroma', 'Chakra Petch']) {
      final loader = FontLoader(name);
      for (final file
          in name == 'Michroma'
              ? ['Michroma-Regular.ttf']
              : [
                  'ChakraPetch-Regular.ttf',
                  'ChakraPetch-Medium.ttf',
                  'ChakraPetch-SemiBold.ttf',
                  'ChakraPetch-Bold.ttf',
                ]) {
        loader.addFont(rootBundle.load('assets/fonts/$file'));
      }
      await loader.load();
    }
  });
  testWidgets(
    'confirmed result has a separated, emphasized footer on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _show(
        tester,
        const Change(
          id: 'c',
          action: ChangeAction.createItem,
          itemTitle: 'Appointment',
          fields: [],
          state: ChangeState.confirmed,
        ),
      );
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Confirmed')).style?.fontWeight,
        FontWeight.w600,
      );
      expect(
        tester.getTopLeft(find.text('Confirmed')).dy -
            tester.getBottomLeft(find.text('Appointment')).dy,
        greaterThanOrEqualTo(20),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/confirmed-card.png'),
      );
      expect(tester.takeException(), isNull);
    },
  );

  test('legacy labelled booking notes produce separate preview rows', () {
    final rows = previewRows(
      _change([
        _f(
          'notes',
          '- Phone: 020-1234567\n- Booking reference: 00123456789\n- Bring ID',
        ),
      ]),
    );
    expect(rows.map((r) => r.label), ['Phone', 'Booking reference', 'Notes']);
    expect(rows[0].newValue, '020-1234567');
    expect(rows[1].newValue, '00123456789');
    expect(rows.last.bullets, ['Bring ID']);
  });

  test('formatters read naturally', () {
    expect(durationText(45), '45 minutes');
    expect(durationText(1), '1 minute');
    expect(durationText(60), '1 hour');
    expect(durationText(90), '1 hour 30 minutes');
    expect(durationText(120), '2 hours');
    expect(durationText(1440), '1 day');
    expect(offsetLabel(10), '10 minutes');
    expect(offsetLabel(120), '2 hours');
    expect(offsetLabel(2880), '2 days');
    expect(offsetLabel(10080), '1 week');
    expect(kindLabel(ItemKind.event), 'Event');
    expect(kindLabel(ItemKind.task), 'Task');
    expect(kindLabel(ItemKind.reminder), 'Reminder');
    expect(noteLines('- Bring glasses\n* Ref: AB12\n\nplain line'), [
      'Bring glasses',
      'Ref: AB12',
      'plain line',
    ]);
    final capped = noteLines('- ${'x' * 5000}');
    expect(capped.join().length, lessThanOrEqualTo(601));
    expect(capped.last.endsWith('…'), isTrue);
  });

  testWidgets('previews show the title once', (tester) async {
    await _show(tester, _change([_f('title', 'Fitting'), _f('kind', 'event')]));
    expect(find.text('Fitting'), findsOneWidget);
    expect(find.text('Title:'), findsNothing);
  });

  testWidgets('starts and ends carry the timezone', (tester) async {
    await _show(
      tester,
      _change([
        _f('start_at', '2026-11-20T14:30:00+01:00'),
        _f('start_timezone', 'Europe/Amsterdam'),
        _f('end_at', '2026-11-20T09:15:00-05:00'),
        _f('end_timezone', 'America/New_York'),
      ]),
    );
    expect(find.text('Fri 20 Nov 14:30 (Europe/Amsterdam)'), findsOneWidget);
    expect(find.text('Fri 20 Nov 09:15 (America/New_York)'), findsOneWidget);
    expect(find.textContaining('timezone'), findsNothing);
  });

  testWidgets('end falls back to the start timezone and item timezone', (
    tester,
  ) async {
    await _show(
      tester,
      _change([
        _f('start_at', '2026-11-20T14:30:00+01:00'),
        _f('end_at', '2026-11-20T15:15:00+01:00'),
        _f('timezone', 'Europe/Amsterdam'),
      ]),
    );
    expect(find.text('Fri 20 Nov 14:30 (Europe/Amsterdam)'), findsOneWidget);
    expect(find.text('Fri 20 Nov 15:15 (Europe/Amsterdam)'), findsOneWidget);
    expect(find.text('Timezone:'), findsNothing);
  });

  testWidgets('a new item hides its open status', (tester) async {
    await _show(tester, _change([_f('status', 'open'), _f('kind', 'event')]));
    expect(find.text('Status:'), findsNothing);
    expect(find.text('Type:'), findsOneWidget);
  });

  testWidgets('reminder chips are compact, not full width', (tester) async {
    await _show(
      tester,
      _change(const [], offsets: const [1440], choices: _choices),
    );
    expect(tester.getSize(find.text('10 minutes')).width, lessThan(200));
    final chip = find.ancestor(
      of: find.text('10 minutes'),
      matching: find.byType(Container),
    );
    expect(tester.getSize(chip.first).width, lessThan(200));
    expect(tester.getSize(chip.first).height, greaterThanOrEqualTo(44));
  });

  testWidgets('duration reads with its unit', (tester) async {
    await _show(
      tester,
      _change([_f('duration_minutes', '45'), _f('kind', 'event')]),
    );
    expect(find.text('Duration:'), findsOneWidget);
    expect(find.text('45 minutes'), findsOneWidget);
  });

  testWidgets('address and appointment labels', (tester) async {
    await _show(
      tester,
      _change([
        _f('location', 'Kinkerstraat 123, Amsterdam'),
        _f('location_kind', 'address'),
        _f('kind', 'event'),
      ]),
    );
    expect(find.text('Address:'), findsOneWidget);
    expect(find.text('Kinkerstraat 123, Amsterdam'), findsOneWidget);
    expect(find.text('Type:'), findsOneWidget);
    expect(find.text('Event'), findsOneWidget);
    expect(find.text('Location:'), findsNothing);
  });

  testWidgets('notes use the chat Markdown renderer', (tester) async {
    final launcher = PreviewLauncher();
    await _show(
      tester,
      _change([
        _f(
          'notes',
          '- Bring **glasses**\n- [site](https://x.example)\n- <b>bold</b>\n- Ask for Sam on 020 123 4567',
        ),
      ]),
      launcher: launcher,
    );
    expect(find.text('Notes:'), findsOneWidget);
    expect(find.byType(ChatMarkdown), findsOneWidget);
    expect(find.text('Bring glasses', findRichText: true), findsOneWidget);
    expect(find.text('<b>bold</b>'), findsOneWidget);
    expect(find.text('•'), findsNWidgets(4));
    await tester.tap(find.text('site', findRichText: true));
    await tester.pump();
    expect(launcher.opened.toString(), 'https://x.example');
    await tester.tapAt(
      tester.getTopRight(
            find.textContaining('020 123 4567', findRichText: true),
          ) -
          const Offset(20, -8),
    );
    await tester.pump();
    expect(launcher.opened.toString(), 'tel:0201234567');
  });

  testWidgets('reminder chips toggle and send the new offsets', (tester) async {
    final repository = await _show(
      tester,
      _change(
        [_f('reminders', '1 day, 1 hour')],
        offsets: const [1440, 60],
        choices: _choices,
      ),
    );
    expect(find.text('Reminders:'), findsNothing);
    await tester.tap(find.text('10 minutes'));
    await tester.pumpAndSettle();
    expect(repository.reminderCalls.single, [1440, 60, 10]);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(repository.reminderCalls.last, isEmpty);
    expect(
      tester.getSize(find.text('1 week').hitTestable().first).height,
      greaterThan(0),
    );
  });

  testWidgets('chips are disabled once confirmed', (tester) async {
    final repository = await _show(
      tester,
      _change(
        const [],
        state: ChangeState.confirmed,
        offsets: const [1440],
        choices: _choices,
      ),
    );
    await tester.tap(find.text('10 minutes'));
    await tester.pumpAndSettle();
    expect(repository.reminderCalls, isEmpty);
  });

  test('a delete preview reads as plain rows', () {
    final change = Change(
      id: 'd',
      action: ChangeAction.deleteItem,
      itemTitle: 'Dentist',
      fields: [
        _f('item', 'Deleted', 'Dentist'),
        _f('reminders', 'Removed', 'Scheduled'),
        _f(
          'email source',
          'Deleted unless another item uses it',
          'Original email and attachments',
        ),
      ],
      state: ChangeState.pending,
    );
    expect(actionLabel(ChangeAction.deleteItem), 'DELETE ITEM');
    expect(previewRows(change).map((r) => r.label), [
      'Item',
      'Reminders',
      'Email source',
    ]);
  });
}
