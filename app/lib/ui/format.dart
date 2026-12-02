import '../domain/capture.dart';
import '../domain/entry.dart';
import '../domain/item.dart';
import 'date_names.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// A date as 2026-11-27.
String isoDate(DateTime t) => '${t.year}-${_two(t.month)}-${_two(t.day)}';

/// 24-hour time, as in the mockups: 07:30.
String clock(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

/// A timed item's time: `09:00–09:30`, `09:15`, or `Due 17:00`.
String timeRange(Item item) {
  final start = item.startAt;
  if (start == null) return 'Due ${clock(item.dueAt!)}';
  final end = item.timedEnd;
  return end == null ? clock(start) : '${clock(start)}–${clock(end)}';
}

/// A date and time as the mockups show them: Fri 13 Nov 09:00.
String dateTime(DateTime t) =>
    '${shortDay(t)} ${t.day} ${shortMonth(t.month)} ${clock(t)}';

/// The model cost of a reply. Amounts under a hundredth of a cent show as a bound.
String cost(double eur) =>
    eur < 0.0001 ? '<€0.0001' : '€${eur.toStringAsFixed(4)}';

/// The heading of a preview card.
String actionLabel(ChangeAction? action) => switch (action) {
  ChangeAction.createItem => 'CREATE ITEM',
  ChangeAction.deleteCapture => 'DELETE EMAIL SOURCE',
  ChangeAction.cancelItem => 'CANCEL ITEM',
  ChangeAction.deleteItem => 'DELETE ITEM',
  ChangeAction.completeItem => 'COMPLETE ITEM',
  ChangeAction.createProfile => 'ADD PROFILE',
  ChangeAction.updateProfile => 'CHANGE PROFILE',
  ChangeAction.updateItem || null => 'CHANGE ITEM',
};

/// The name of a changed field, as the preview shows it.
String fieldLabel(String name) => switch (name) {
  'start_at' => 'Starts',
  'end_at' => 'Ends',
  'start_date' => 'Starts',
  'end_date' => 'Ends',
  'due_date' => 'Deadline',
  'kind' => 'Type',
  'color' => 'Colour',
  'date_end' => 'Date boundary',
  'location_kind' => 'Location type',
  'start_timezone' => 'Departure / start timezone',
  'end_timezone' => 'Arrival / end timezone',
  'duration_minutes' => 'Duration',
  'priority' => 'Priority',
  'location' => 'Location',
  'phone' => 'Phone',
  'email' => 'Email',
  'website' => 'Website',
  'booking_reference' => 'Booking reference',
  'details' => 'Details',
  'list' => 'List',
  'profile' => 'Profile',
  'recurrence' => 'Repeats',
  'name' => 'Name',
  'remind_before_minutes' => 'Remind before (minutes)',
  'due_at' => 'Deadline',
  'remind_at' => 'Remind at',
  'reminders' => 'Reminders',
  'nag_minutes' => 'Nag interval (minutes)',
  'title' => 'Title',
  'notes' => 'Notes',
  'status' => 'Status',
  'shown_on' => 'Shown on',
  'timezone' => 'Timezone',
  'item' => 'Item',
  'email source' => 'Email source',
  _ => name,
};

final _offset = RegExp(r'([+-])(\d\d):(\d\d)$');

/// A field value: a time as "Fri 13 Nov 09:00", an empty value as "None".
/// A time with an explicit offset shows the wall clock at that offset, as written.
String fieldValue(String value) {
  if (value.isEmpty) return 'None';
  final date = DateTime.tryParse(value);
  if (date == null || !value.contains('T')) return value;
  final match = _offset.firstMatch(value);
  if (match != null) {
    final minutes =
        (int.parse(match[2]!) * 60 + int.parse(match[3]!)) *
        (match[1] == '-' ? -1 : 1);
    return dateTime(date.toUtc().add(Duration(minutes: minutes)));
  }
  return dateTime(date.toLocal());
}

/// "45 minutes", "1 hour 30 minutes", "2 days".
String durationText(int minutes) {
  String unit(int n, String name) => '$n $name${n == 1 ? '' : 's'}';
  if (minutes >= 1440 && minutes % 1440 == 0) {
    return unit(minutes ~/ 1440, 'day');
  }
  final hours = minutes ~/ 60, rest = minutes % 60;
  return [
    if (hours > 0) unit(hours, 'hour'),
    if (rest > 0 || hours == 0) unit(rest, 'minute'),
  ].join(' ');
}

/// A reminder offset as a chip label: "10 minutes", "1 day", "1 week".
String offsetLabel(int minutes) {
  if (minutes % 10080 == 0) {
    final weeks = minutes ~/ 10080;
    return '$weeks week${weeks == 1 ? '' : 's'}';
  }
  return durationText(minutes);
}

/// The Reminders row: offsets before the start, then an event's start notification.
String? remindersLabel(List<int> offsets, {required bool atStart}) {
  if (offsets.isEmpty) return atStart ? 'At start' : null;
  final before = '${offsets.map(offsetLabel).join(', ')} before';
  return atStart ? '$before, at start' : before;
}

String kindLabel(ItemKind kind) => switch (kind) {
  ItemKind.event => 'Event',
  ItemKind.task => 'Task',
  ItemKind.reminder => 'Reminder',
};

/// Notes as lines without their list markers; the screens show them as a Markdown list.
/// At most [maxChars] characters show; a cut ends with an ellipsis.
List<String> noteLines(String notes, {int maxChars = 600}) {
  final lines = <String>[];
  var used = 0;
  for (final raw in notes.split('\n')) {
    var line = raw.trim();
    if (line.startsWith('- ') || line.startsWith('* ')) {
      line = line.substring(2).trim();
    }
    if (line.isEmpty) continue;
    if (used + line.length > maxChars) {
      lines.add('${line.substring(0, maxChars - used)}…');
      return lines;
    }
    lines.add(line);
    used += line.length;
  }
  return lines;
}

/// When an email candidate happens, as one short phrase: "Fri 20 Nov 14:30" or "Due 20 Nov".
String candidateWhen(CaptureCandidate c) {
  if (c.startAt.isNotEmpty) return fieldValue(c.startAt);
  if (c.startDate.isNotEmpty) return c.startDate;
  if (c.dueAt.isNotEmpty) return 'Due ${fieldValue(c.dueAt)}';
  if (c.dueDate.isNotEmpty) return 'Due ${c.dueDate}';
  return '';
}
