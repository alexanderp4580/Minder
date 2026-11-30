import 'dart:math' as math;

import 'item.dart';

/// The shortest block, in minutes: one 12 px line of text and its padding at 1 px a
/// minute. Longer items draw exactly their length.
const minBlockMinutes = 25;
const _dayMinutes = 24 * 60;

/// Date-only items and timed items of 24 hours or more have no place on a time axis.
bool isAllDay(Item item) {
  if (item.startDate != null || item.dueDate != null) return true;
  final begin = item.startAt ?? item.dueAt, end = item.timedEnd;
  return begin != null &&
      end != null &&
      end.difference(begin) >= const Duration(hours: 24);
}

/// One item's part of one day on the time grid, in minutes from local midnight.
class TimedBlock {
  const TimedBlock({
    required this.item,
    required this.start,
    required this.end,
    required this.drawnEnd,
    required this.column,
    required this.columns,
  });
  final Item item;

  /// [end] equals [start] for an item with only a start or a deadline.
  final int start, end;

  /// Where the drawn block ends: [end], or [minBlockMinutes] after [start] when the
  /// item is shorter.
  final int drawnEnd;

  /// The block's column and the number of columns in its overlap cluster.
  final int column, columns;
}

int _minuteOf(DateTime t, DateTime day) {
  final local = t.toLocal();
  if (local.isBefore(day)) return 0;
  if (!local.isBefore(DateTime(day.year, day.month, day.day + 1))) {
    return _dayMinutes;
  }
  return local.hour * 60 + local.minute;
}

/// The timed items of [day], clipped to the day and split into side-by-side columns
/// wherever their drawn blocks overlap.
List<TimedBlock> layoutDay(List<Item> items, DateTime day) {
  final segments = <({Item item, int start, int end, int drawnEnd})>[];
  for (final item in items) {
    if (isAllDay(item) || !item.occursOn(day)) continue;
    final start = _minuteOf((item.startAt ?? item.dueAt)!, day);
    final end = item.timedEnd == null ? start : _minuteOf(item.timedEnd!, day);
    segments.add((
      item: item,
      start: start,
      end: end,
      drawnEnd: math.max(end, start + minBlockMinutes),
    ));
  }
  segments.sort((a, b) {
    final byStart = a.start.compareTo(b.start);
    if (byStart != 0) return byStart;
    final byEnd = b.end.compareTo(a.end);
    return byEnd != 0 ? byEnd : a.item.id.compareTo(b.item.id);
  });
  final out = <TimedBlock>[];
  var cluster = <(int, ({Item item, int start, int end, int drawnEnd}))>[];
  var columnEnds = <int>[];
  var clusterEnd = -1;
  void close() {
    for (final (column, s) in cluster) {
      out.add(
        TimedBlock(
          item: s.item,
          start: s.start,
          end: s.end,
          drawnEnd: s.drawnEnd,
          column: column,
          columns: columnEnds.length,
        ),
      );
    }
    cluster = [];
    columnEnds = [];
    clusterEnd = -1;
  }

  for (final s in segments) {
    if (cluster.isNotEmpty && s.start >= clusterEnd) close();
    var column = columnEnds.indexWhere((end) => end <= s.start);
    if (column < 0) {
      column = columnEnds.length;
      columnEnds.add(0);
    }
    columnEnds[column] = s.drawnEnd;
    cluster.add((column, s));
    clusterEnd = math.max(clusterEnd, s.drawnEnd);
  }
  close();
  return out;
}

/// The minute the time grid opens at: an hour before now when [days] include today,
/// else 30 minutes before the first timed item, else 08:00.
int openingMinute(List<DateTime> days, DateTime now, List<Item> items) {
  final today = DateTime(now.year, now.month, now.day);
  final int minute;
  if (days.contains(today)) {
    minute = now.hour * 60 + now.minute - 60;
  } else {
    final starts = [
      for (final day in days)
        for (final block in layoutDay(items, day)) block.start,
    ];
    minute = starts.isEmpty ? 8 * 60 : starts.reduce(math.min) - 30;
  }
  return minute.clamp(0, _dayMinutes);
}

/// An item's bar across a run of day columns, with its lane below the dates.
class LaneSpan {
  const LaneSpan(
    this.item,
    this.first,
    this.last,
    this.before,
    this.after,
    this.lane,
  );
  final Item item;
  final int first, last, lane;

  /// Whether the item continues before the first or after the last column.
  final bool before, after;
}

/// Puts each item that occurs in the [days] columns from [start] in the first lane
/// where it overlaps nothing; longer bars claim lanes first.
List<LaneSpan> assignLanes(Iterable<Item> items, DateTime start, int days) {
  DateTime day(int d) => DateTime(start.year, start.month, start.day + d);
  final runs = <(Item, int, int)>[];
  for (final item in items) {
    final on = [
      for (var d = 0; d < days; d++)
        if (item.occursOn(day(d))) d,
    ];
    if (on.isNotEmpty) runs.add((item, on.first, on.last));
  }
  runs.sort((a, b) {
    final byLength = (b.$3 - b.$2).compareTo(a.$3 - a.$2);
    return byLength != 0 ? byLength : a.$1.id.compareTo(b.$1.id);
  });
  final lanes = <List<(int, int)>>[];
  return [
    for (final (item, first, last) in runs)
      LaneSpan(
        item,
        first,
        last,
        item.occursOn(day(-1)),
        item.occursOn(day(days)),
        _claim(lanes, first, last),
      ),
  ];
}

int _claim(List<List<(int, int)>> lanes, int first, int last) {
  var lane = 0;
  while (lane < lanes.length &&
      lanes[lane].any((t) => first <= t.$2 && last >= t.$1)) {
    lane++;
  }
  if (lane == lanes.length) lanes.add([]);
  lanes[lane].add((first, last));
  return lane;
}
