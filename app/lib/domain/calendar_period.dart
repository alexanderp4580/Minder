/// The three calendar views, in the order the switch shows them.
enum CalendarView { day, week, month }

DateTime _date(DateTime t) => DateTime(t.year, t.month, t.day);

/// The Monday on or before [day].
DateTime weekStart(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - 1));

/// The Monday on or before the first of [month]; the month grid shows six weeks from it.
DateTime monthGridStart(DateTime month) =>
    weekStart(DateTime(month.year, month.month));

/// The half-open range of local dates a view shows around [selected].
({DateTime from, DateTime to}) periodRange(
  CalendarView view,
  DateTime selected,
) {
  final from = switch (view) {
    CalendarView.day => _date(selected),
    CalendarView.week => weekStart(selected),
    CalendarView.month => monthGridStart(selected),
  };
  final days = switch (view) {
    CalendarView.day => 1,
    CalendarView.week => 7,
    CalendarView.month => 42,
  };
  return (from: from, to: DateTime(from.year, from.month, from.day + days));
}

/// The day selected after moving [step] periods. A month move selects its first day.
DateTime stepSelected(CalendarView view, DateTime selected, int step) =>
    switch (view) {
      CalendarView.day => DateTime(
        selected.year,
        selected.month,
        selected.day + step,
      ),
      CalendarView.week => DateTime(
        selected.year,
        selected.month,
        selected.day + 7 * step,
      ),
      CalendarView.month => DateTime(selected.year, selected.month + step),
    };
