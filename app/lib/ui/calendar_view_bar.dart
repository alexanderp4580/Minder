import 'package:flutter/material.dart';

import '../domain/calendar_period.dart';
import 'date_names.dart';
import 'carbon_icon.dart';
import 'tokens.dart';

/// The period heading and its second line: `November` / `2026`, `23–29 Nov` / `2026`,
/// `Thursday` / `26 Nov 2026`.
({String title, String subtitle}) periodTitle(
  CalendarView view,
  DateTime selected,
) {
  switch (view) {
    case CalendarView.month:
      return (title: monthName(selected.month), subtitle: '${selected.year}');
    case CalendarView.day:
      return (
        title: dayName(selected),
        subtitle:
            '${selected.day} ${shortMonth(selected.month)} ${selected.year}',
      );
    case CalendarView.week:
      final first = weekStart(selected);
      final last = DateTime(first.year, first.month, first.day + 6);
      final title = first.month == last.month
          ? '${first.day}–${last.day} ${shortMonth(last.month)}'
          : '${first.day} ${shortMonth(first.month)} – ${last.day} ${shortMonth(last.month)}';
      final subtitle = first.year == last.year
          ? '${first.year}'
          : '${first.year}–${last.year}';
      return (title: title, subtitle: subtitle);
  }
}

/// Day / Week / Month and Today, above the period bar in every view.
class CalendarViewRow extends StatelessWidget {
  const CalendarViewRow({
    super.key,
    required this.view,
    required this.onView,
    required this.onToday,
  });
  final CalendarView view;
  final ValueChanged<CalendarView> onView;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Row(
          children: [
            for (final (i, v) in CalendarView.values.indexed)
              Expanded(
                child: _Segment(
                  label: _labels[v]!,
                  selected: v == view,
                  first: i == 0,
                  beforeSelected:
                      i + 1 < CalendarView.values.length &&
                      CalendarView.values[i + 1] == view,
                  onTap: () => onView(v),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(width: Tokens.relatedGap),
      OutlinedButton(onPressed: onToday, child: const Text('Today')),
    ],
  );

  static const _labels = {
    CalendarView.day: 'Day',
    CalendarView.week: 'Week',
    CalendarView.month: 'Month',
  };
}

/// A brand segment: Edge outline on Panel, Signal fill with White text when selected.
class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.first,
    required this.beforeSelected,
    required this.onTap,
  });
  final String label;
  final bool selected, first, beforeSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final edge = BorderSide(color: selected ? Tokens.signal : Tokens.edge);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      // Its own Material: ink on the Scaffold would sit under the orbital artwork.
      child: Material(
        color: selected ? Tokens.signal : Tokens.panel,
        shape: Border(
          top: edge,
          bottom: edge,
          left: first || selected ? edge : BorderSide.none,
          right: beforeSelected ? BorderSide.none : edge,
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Tokens.minTarget),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.28,
                  color: selected ? Tokens.white : Tokens.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The period heading, its second line and the grouped previous/next arrows.
class CalendarPeriodBar extends StatelessWidget {
  const CalendarPeriodBar({
    super.key,
    required this.view,
    required this.selected,
    required this.onPrevious,
    required this.onNext,
  });
  final CalendarView view;
  final DateTime selected;
  final VoidCallback onPrevious, onNext;

  @override
  Widget build(BuildContext context) {
    final (:title, :subtitle) = periodTitle(view, selected);
    final unit = view.name;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Tokens.muted,
                    letterSpacing: 1.12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Tokens.sectionGap),
          IconButton(
            tooltip: 'Previous $unit',
            onPressed: onPrevious,
            icon: const CarbonIcon(CarbonGlyph.left),
          ),
          const SizedBox(width: Tokens.gap),
          IconButton(
            tooltip: 'Next $unit',
            onPressed: onNext,
            icon: const CarbonIcon(CarbonGlyph.right),
          ),
        ],
      ),
    );
  }
}
