import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../application/calendar_controller.dart';
import '../domain/calendar_layout.dart';
import '../domain/calendar_period.dart';
import 'calendar_month_view.dart';
import 'calendar_span_bar.dart';
import 'calendar_time_grid.dart';
import 'date_names.dart';
import 'tokens.dart';

/// Monday to Sunday of the week that holds [anchor]: a day-header row, the all-day lanes
/// and a time grid. Tapping a day opens it in the day view, where items are wide enough
/// to tap.
class CalendarWeekView extends StatelessWidget {
  const CalendarWeekView({
    super.key,
    required this.controller,
    required this.anchor,
    required this.gutter,
    required this.gridKey,
    required this.initialOffset,
    required this.onScroll,
  });
  final CalendarController controller;
  final DateTime anchor;
  final double gutter;
  final Key gridKey;
  final double initialOffset;
  final ValueChanged<double> onScroll;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final days = periodDays(CalendarView.week, anchor);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: Tokens.sectionGap),
          CalendarLoadError(controller: c),
          _DayHeaders(controller: c, days: days),
          const SizedBox(height: Tokens.gap),
          _AllDayLanes(controller: c, days: days),
          const SizedBox(height: Tokens.gap),
          const Divider(height: 1, color: Tokens.line),
          Expanded(
            child: CalendarTimeGrid(
              key: gridKey,
              days: days,
              items: c.items,
              clock: () => c.now,
              initialOffset: initialOffset,
              onScroll: onScroll,
              onDay: c.openDay,
            ),
          ),
        ],
      ),
    );
  }
}

/// The weekday over the date for each column. Today is underlined; the selected day has
/// the inset Signal frame, as in the month grid.
class _DayHeaders extends StatelessWidget {
  const _DayHeaders({required this.controller, required this.days});
  final CalendarController controller;
  final List<DateTime> days;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final face = math.max(
      Tokens.minTarget,
      MediaQuery.textScalerOf(context).scale(16) * 1.2 + 16,
    );
    return Row(
      children: [
        SizedBox(width: hourColumnWidth(context)),
        for (final (i, day) in days.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: day == c.selected,
              label: '${dayName(day)} ${day.day} ${shortMonth(day.month)}',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => c.openDay(day),
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                child: Column(
                  children: [
                    Text(
                      weekdayLabels[i],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Tokens.muted,
                        letterSpacing: 1,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      key: day == c.selected
                          ? const ValueKey('week-selection')
                          : null,
                      width: Tokens.minTarget,
                      height: face,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: day == c.selected
                              ? Tokens.signal
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        '${day.day}',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.2,
                          fontWeight: day == c.today
                              ? FontWeight.w700
                              : FontWeight.w500,
                          decoration: day == c.today
                              ? TextDecoration.underline
                              : null,
                          decorationColor: Tokens.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The week's all-day items as month-style lanes; at most three lanes in view, more
/// scroll inside the area.
class _AllDayLanes extends StatelessWidget {
  const _AllDayLanes({required this.controller, required this.days});
  final CalendarController controller;
  final List<DateTime> days;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final spans = assignLanes(c.items.where(isAllDay), days.first, 7);
    if (spans.isEmpty) return const SizedBox.shrink();
    final bar = spanBarHeight(context), lane = bar + 4;
    final lanes = spans.fold(0, (n, s) => math.max(n, s.lane + 1));
    final height = lanes * lane - 4;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: 3 * lane - 4),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(left: hourColumnWidth(context)),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final column = constraints.maxWidth / 7;
              return SizedBox(
                height: height,
                child: Stack(
                  children: [
                    for (final s in spans)
                      Positioned(
                        left: s.first * column + 1,
                        width: (s.last - s.first + 1) * column - 2,
                        top: s.lane * lane,
                        height: bar,
                        child: CalendarSpanBar(
                          key: ValueKey('allday-${s.item.id}'),
                          span: s,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
