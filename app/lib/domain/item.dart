import 'wire_value.dart';

/// Where an item is in its life.
enum ItemStatus implements WireValue {
  open('open'),
  inProgress('in_progress'),
  done('done'),
  cancelled('cancelled');

  const ItemStatus(this.wire);
  @override
  final String wire;

  bool get finished => this == done || this == cancelled;
}

/// What an item is. Older items have none and count as tasks.
enum ItemKind implements WireValue {
  task('task'),
  event('event'),
  reminder('reminder');

  const ItemKind(this.wire);
  @override
  final String wire;
}

/// One of the six label colours.
enum ItemColor implements WireValue {
  blue('blue'),
  teal('teal'),
  green('green'),
  amber('amber'),
  lilac('lilac'),
  slate('slate');

  const ItemColor(this.wire);
  @override
  final String wire;
}

/// Whether a location is a street address (opens Maps) or a plain label such as Home.
enum LocationKind implements WireValue {
  address('address'),
  label('label');

  const LocationKind(this.wire);
  @override
  final String wire;
}

/// Whether a date-only range includes its end date. None keeps the older exclusive end.
enum DateEnd implements WireValue {
  inclusive('inclusive'),
  checkout('checkout');

  const DateEnd(this.wire);
  @override
  final String wire;
}

class Detail {
  const Detail({required this.label, required this.value});
  final String label, value;
}

class Item {
  const Item({
    required this.id,
    required this.title,
    required this.status,
    this.startAt,
    this.endAt,
    this.startDate,
    this.endDate,
    this.dueDate,
    this.sourceIds = const [],
    this.startLocal = '',
    this.endLocal = '',
    this.startTimezone = '',
    this.endTimezone = '',

    this.dueAt,
    this.remindAt,
    this.completedAt,
    this.durationMinutes = 0,
    this.priority = 0,
    this.version = 0,
    this.location = '',
    this.locationKind,
    this.color = ItemColor.slate,
    this.dateEnd,
    this.phone = '',
    this.email = '',
    this.website = '',
    this.bookingReference = '',
    this.details = const [],
    this.list = '',
    this.repeat = '',
    this.kind,
    this.notes = '',
    this.reminderOffsets = const [],
  });
  final String id, title, location, list, repeat, notes;
  final ItemStatus status;
  final ItemKind? kind;
  final String phone, email, website, bookingReference;
  final ItemColor color;
  final LocationKind? locationKind;
  final DateEnd? dateEnd;
  final List<Detail> details;

  /// Minutes before the start or deadline at which a reminder fires.
  final List<int> reminderOffsets;
  final DateTime? startAt, dueAt, endAt, startDate, endDate, dueDate, remindAt;

  /// When a done task was finished.
  final DateTime? completedAt;
  final List<String> sourceIds;
  final String startLocal, endLocal, startTimezone, endTimezone;
  final int durationMinutes, priority, version;

  /// The time an item shows on the calendar: the start, else the deadline.
  DateTime? get placedAt => startAt ?? startDate ?? dueAt ?? dueDate;

  /// Where a timed item ends: its end time, else its start plus its duration.
  DateTime? get timedEnd =>
      endAt ??
      (startAt != null && durationMinutes > 0
          ? startAt!.add(Duration(minutes: durationMinutes))
          : null);

  /// The item's length in minutes: from the start to [timedEnd], else the duration.
  int get lengthMinutes {
    final start = startAt, end = timedEnd;
    return start != null && end != null
        ? end.difference(start).inMinutes
        : durationMinutes;
  }

  bool occursOn(DateTime day) {
    final begin = startDate ?? startAt ?? dueDate ?? dueAt;
    if (begin == null) return false;
    final low = DateTime(day.year, day.month, day.day),
        high = DateTime(day.year, day.month, day.day + 1);
    final end = switch (endDate) {
      null => timedEnd,
      final date when dateEnd == DateEnd.inclusive => DateTime(
        date.year,
        date.month,
        date.day + 1,
      ),
      final date => date,
    };
    return end == null
        ? !begin.isBefore(low) && begin.isBefore(high)
        : begin.isBefore(high) && end.isAfter(low);
  }

  bool get done => status.finished;

  /// The server notifies an open event at its start.
  bool get notifiesAtStart =>
      kind == ItemKind.event && !done && (startAt ?? startDate) != null;
}
