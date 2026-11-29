const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Weekday labels of the month grid and the week header, Monday first.
const weekdayLabels = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

String monthName(int month) => _months[month - 1];
String shortMonth(int month) => _months[month - 1].substring(0, 3);
String dayName(DateTime day) => _days[day.weekday - 1];
String shortDay(DateTime day) => dayName(day).substring(0, 3);

/// `Thursday, 26 Nov`: the agenda heading.
String agendaDate(DateTime day) =>
    '${dayName(day)}, ${day.day} ${shortMonth(day.month)}';
