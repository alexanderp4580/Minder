import 'package:flutter/material.dart';

import '../application/calendar_controller.dart';
import '../domain/calendar_layout.dart';
import '../domain/item.dart';
import 'calendar_month_view.dart';
import 'calendar_time_grid.dart';
import 'item_colours.dart';
import 'tokens.dart';

/// One day: its all-day bars above a minute-by-minute time grid.
class CalendarDayView extends StatelessWidget {
  const CalendarDayView({
    super.key,
    required this.controller,
    required this.gutter,
    required this.gridKey,
    required this.initialOffset,
    required this.onScroll,
    required this.onItem,
  });
  final CalendarController controller;
  final double gutter;

  /// Changes when the grid must open at a new position.
  final Key gridKey;
  final double initialOffset;
  final ValueChanged<double> onScroll;
  final ValueChanged<Item> onItem;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final day = c.selected;
    final allDay = [
      for (final item in c.items)
        if (isAllDay(item) && item.occursOn(day)) item,
    ];
    final empty = !c.loading && !c.items.any((i) => i.occursOn(day));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(gutter, Tokens.relatedGap, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CalendarLoadError(controller: c),
              if (empty && c.error == null)
                const Text(
                  'Nothing planned.',
                  style: TextStyle(color: Tokens.muted),
                ),
              if (allDay.isNotEmpty) _AllDayBars(items: allDay, onItem: onItem),
            ],
          ),
        ),
        const SizedBox(height: Tokens.gap),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          child: const Divider(height: 1, color: Tokens.line),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            child: CalendarTimeGrid(
              key: gridKey,
              days: [day],
              items: c.items,
              clock: () => c.now,
              initialOffset: initialOffset,
              onScroll: onScroll,
              onItem: onItem,
            ),
          ),
        ),
      ],
    );
  }
}

/// Up to two 44 px bars in view; more scroll inside the area.
class _AllDayBars extends StatelessWidget {
  const _AllDayBars({required this.items, required this.onItem});
  final List<Item> items;
  final ValueChanged<Item> onItem;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      maxHeight: 2 * Tokens.minTarget + Tokens.gap,
    ),
    child: SingleChildScrollView(
      child: Column(
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const SizedBox(height: Tokens.gap),
            Semantics(
              button: true,
              label: 'All day, ${item.title}',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => onItem(item),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: Tokens.minTarget,
                  ),
                  width: double.infinity,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      itemColour(item.color).withValues(alpha: .28),
                      Tokens.panel,
                    ),
                    border: Border(
                      left: BorderSide(width: 2, color: itemColour(item.color)),
                    ),
                  ),
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: item.done ? Tokens.muted : Tokens.text,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
