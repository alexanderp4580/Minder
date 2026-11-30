import 'package:flutter/material.dart';

import '../application/calendar_controller.dart';
import '../domain/calendar_period.dart';
import '../domain/capture_repository.dart';
import '../domain/link_launcher.dart';
import 'calendar_item_card.dart';
import 'date_names.dart';
import 'calendar_week.dart';
import 'tokens.dart';

/// The six-week grid of [month]: weekday labels and week rows with named bars.
class CalendarMonthGrid extends StatelessWidget {
  const CalendarMonthGrid({
    super.key,
    required this.controller,
    required this.month,
  });
  final CalendarController controller;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final start = monthGridStart(month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final d in weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Tokens.muted,
                      letterSpacing: 1,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (var w = 0; w < 6; w++) ...[
          if (w > 0) const SizedBox(height: Tokens.gap),
          CalendarWeek(
            start: DateTime(start.year, start.month, start.day + w * 7),
            index: w,
            items: c.items,
            month: month,
            selected: c.selected,
            today: c.today,
            onSelect: c.select,
          ),
        ],
      ],
    );
  }
}

/// The selected day's items under the month grid.
class CalendarAgenda extends StatelessWidget {
  const CalendarAgenda({
    super.key,
    required this.controller,
    this.sourceRepository,
    this.linkLauncher,
  });
  final CalendarController controller;
  final CaptureRepository? sourceRepository;
  final LinkLauncher? linkLauncher;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final items = c.selectedItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Tokens.minTarget),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              agendaDate(c.selected),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: Tokens.relatedGap),
        CalendarLoadError(controller: c),
        if (items.isEmpty && c.error == null && c.covers(c.selected))
          const Text('Nothing planned.', style: TextStyle(color: Tokens.muted)),
        for (final item in items)
          CalendarItemCard(
            key: ValueKey('card-${item.id}'),
            item: item,
            controller: c,
            sourceRepository: sourceRepository,
            linkLauncher: linkLauncher,
          ),
      ],
    );
  }
}

/// The load error and Retry, shown above the content of every view.
class CalendarLoadError extends StatelessWidget {
  const CalendarLoadError({super.key, required this.controller});
  final CalendarController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c.error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(c.error!, style: const TextStyle(color: Tokens.alert)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: c.loading ? null : c.load,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
