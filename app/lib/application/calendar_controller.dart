import 'package:flutter/foundation.dart';

import '../domain/calendar_period.dart';
import '../domain/calendar_period.dart' as period show periodDays;
import '../domain/failure.dart';
import '../domain/entry.dart';
import '../domain/item.dart';
import '../domain/item_repository.dart';
import 'item_deleter.dart';

class CalendarController extends ChangeNotifier implements ItemDeleter {
  CalendarController(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    final today = _day(_now());
    selected = today;
    month = DateTime(today.year, today.month);
  }
  final ItemRepository _repository;
  final DateTime Function() _now;
  late DateTime month, selected;
  CalendarView view = CalendarView.month;

  /// True while the day view shows a day opened from the week, so Back returns there.
  bool returnsToWeek = false;
  bool loading = false;
  String? error;
  bool _disposed = false;
  int _request = 0;
  List<Item> _items = [];

  /// The days the last good load covered: the previous, current and next periods.
  ({DateTime from, DateTime to})? _loaded;

  bool covers(DateTime day) {
    final loaded = _loaded;
    return loaded != null &&
        !day.isBefore(loaded.from) &&
        day.isBefore(loaded.to);
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// The Monday on or before the first of the month.
  DateTime get gridStart => monthGridStart(month);

  DateTime get now => _now();
  DateTime get today => _day(_now());

  /// The day that names the shown period. The month view keeps its month while a
  /// dimmed day of another month is selected.
  DateTime get anchor => view == CalendarView.month ? month : selected;

  /// The days the current view shows, from its first day.
  List<DateTime> get periodDays => period.periodDays(view, anchor);

  List<Item> itemsOn(DateTime day) {
    final out = _items.where((i) => i.occursOn(day)).toList()
      ..sort((a, b) => a.placedAt!.compareTo(b.placedAt!));
    return out;
  }

  List<Item> get items => List.unmodifiable(_items);

  int countOn(DateTime day) => itemsOn(day).length;
  List<Item> get selectedItems => itemsOn(selected);

  Future<void> changeColor(Item item, ItemColor color) async {
    final preview = await _repository.previewColor(item, color);
    try {
      await _repository.confirm(preview.change!.id);
    } catch (_) {
      try {
        await _repository.discard(preview.change!.id);
      } catch (_) {}
      rethrow;
    }
    await load();
  }

  @override
  Future<Entry> previewDelete(Item item) => _repository.previewDelete(item);

  @override
  Future<void> confirmDelete(String changeId) async {
    await _repository.confirm(changeId);
    await load();
  }

  @override
  Future<void> discardDelete(String changeId) async {
    await _repository.discard(changeId);
  }

  Future<void> load() async {
    if (_disposed) return;
    final request = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      // The pager shows the previous and next periods while a drag moves between them.
      final ranges = [
        for (final step in const [0, -1, 1])
          periodRange(view, stepSelected(view, anchor, step)),
      ];
      final lists = await Future.wait(ranges.map(_fetch));
      if (_disposed || request != _request) return;
      _items = {
        for (final list in lists)
          for (final item in list) item.id: item,
      }.values.toList();
      _loaded = (from: ranges[1].from, to: ranges[2].to);
      error = null;
    } catch (e) {
      if (_disposed || request != _request) return;
      error = e is RepositoryFailure
          ? e.message
          : 'Check your connection. Then try again.';
    }
    loading = false;
    if (!_disposed) notifyListeners();
  }

  Future<List<Item>> _fetch(({DateTime from, DateTime to}) range) =>
      _repository.itemsBetween(range.from, range.to);

  Future<void> _show(DateTime day) {
    selected = _day(day);
    month = DateTime(day.year, day.month);
    return load();
  }

  Future<void> _step(int step) => _show(stepSelected(view, anchor, step));

  /// Shows the period that [day] names, as a swipe of the pager settles on it.
  Future<void> showPeriod(DateTime day) => _show(day);

  Future<void> next() => _step(1);
  Future<void> previous() => _step(-1);
  Future<void> goToday() => _show(today);

  /// Opening the page keeps the last view and selects today; Back then leaves the page.
  Future<void> openPage() {
    returnsToWeek = false;
    return goToday();
  }

  /// Switches the view and keeps the selected day.
  Future<void> setView(CalendarView to) {
    view = to;
    returnsToWeek = false;
    return _show(selected);
  }

  Future<void> openDay(DateTime day) {
    returnsToWeek = view == CalendarView.week;
    view = CalendarView.day;
    return _show(day);
  }

  void select(DateTime day) {
    selected = _day(day);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
