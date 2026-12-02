import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minder/application/calendar_controller.dart';
import 'package:minder/data/wire.dart';
import 'package:minder/domain/entry.dart';
import 'package:minder/domain/failure.dart';
import 'package:minder/domain/item.dart';
import 'package:minder/domain/item_repository.dart';
import 'package:minder/domain/link_launcher.dart';

String utc(int y, int m, int d, [int h = 0, int min = 0]) =>
    DateTime(y, m, d, h, min).toUtc().toIso8601String();

Item item(
  String id,
  String title, {
  String? start,
  String? due,
  String status = 'open',
  int duration = 0,
  int priority = 0,
  String location = '',
}) => itemFromJson({
  'id': id,
  'title': title,
  'status': status,
  'start_at': ?start,
  'due_at': ?due,
  'duration_minutes': duration,
  'priority': priority,
  'location': location,
  if (location.isNotEmpty) 'location_kind': 'address',
});

Entry deletePreview(Item item) => entryFromJson({
  'id': 'e-${item.id}',
  'cursor': 1,
  'kind': 'preview',
  'text': 'Delete this item and its data.',
  'created_at': '2026-11-12T10:00:00Z',
  'change': {
    'id': 'c-${item.id}',
    'action': 'delete_item',
    'item_title': item.title,
    'state': 'pending',
    'fields': [
      {'name': 'item', 'old': item.title, 'new': 'Deleted'},
    ],
  },
});

class FakeLauncher implements LinkLauncher {
  final opened = <Uri>[];
  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

Item appointment({
  String endZone = 'Europe/Amsterdam',
  String location = '',
  String notes = '',
  List<int> offsets = const [],
  String kind = 'event',
}) => itemFromJson({
  'id': 'a',
  'title': 'Dentist',
  'status': 'open',
  'kind': kind,
  'start_at': utc(2026, 11, 12, 9),
  'start_local': '2026-11-12T09:00',
  'start_timezone': 'Europe/Amsterdam',
  'end_at': utc(2026, 11, 12, 9, 30),
  'end_local': '2026-11-12T09:30',
  'end_timezone': endZone,
  'duration_minutes': 30,
  'location': location,
  if (location.isNotEmpty) 'location_kind': 'address',
  'notes': notes,
  'reminder_offsets_minutes': offsets,
});

class FakeItems implements ItemRepository {
  @override
  Future<Entry> previewColor(Item item, ItemColor color) async =>
      throw UnimplementedError();
  final requests = <(DateTime, DateTime)>[];

  /// The current period of the latest load, which asks for current, previous, next.
  (DateTime, DateTime) get current => requests[requests.length - 3];
  final confirmed = <String>[], discarded = <String>[];
  List<Item> items = [];
  bool offline = false;
  @override
  Future<Entry> previewDelete(Item item) async => deletePreview(item);
  @override
  Future<Entry> confirm(String changeId) async {
    confirmed.add(changeId);
    items.removeWhere((i) => 'c-${i.id}' == changeId);
    return deletePreview(item('x', 'x'));
  }

  @override
  Future<Entry> discard(String changeId) async {
    discarded.add(changeId);
    return deletePreview(item('x', 'x'));
  }

  @override
  Future<List<Item>> itemsBetween(DateTime from, DateTime to) async {
    requests.add((from, to));
    if (offline) throw const RepositoryFailure('Check your connection.');
    // Like the server: every item that overlaps [from, to).
    return items.where((i) {
      for (
        var d = from;
        d.isBefore(to);
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        if (i.occursOn(d)) return true;
      }
      return false;
    }).toList();
  }
}

CalendarController controller(FakeItems repo) =>
    CalendarController(repo, now: () => DateTime(2026, 11, 12, 10));

class PendingItems extends Fake implements ItemRepository {
  final requests = <Completer<List<Item>>>[];
  @override
  Future<List<Item>> itemsBetween(DateTime from, DateTime to) {
    final result = Completer<List<Item>>();
    requests.add(result);
    return result.future;
  }

  /// Ends the [load]th load (from 0): its current period gets [items].
  void completeLoad(int load, List<Item> items) {
    requests[3 * load].complete(items);
    requests[3 * load + 1].complete([]);
    requests[3 * load + 2].complete([]);
  }

  void failLoad(int load, Object error) {
    for (var i = 0; i < 3; i++) {
      requests[3 * load + i].completeError(error);
    }
  }
}

/// Loads the bundled fonts so calendar goldens render real text.
Future<void> loadCalendarFonts() async {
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
}
