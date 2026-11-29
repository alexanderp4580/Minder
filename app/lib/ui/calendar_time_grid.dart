import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/calendar_layout.dart';
import '../domain/item.dart';
import 'date_names.dart';
import 'format.dart';
import 'item_colours.dart';
import 'tokens.dart';

const _dayMinutes = 24 * 60;

/// What a block says about its time: `09:00–09:30`, `09:15`, or `Due 17:00`.
String blockTime(Item item) {
  final start = item.startAt;
  if (start == null) return 'Due ${clock(item.dueAt!)}';
  final end = item.endAt;
  return end == null ? clock(start) : '${clock(start)}–${clock(end)}';
}

/// The day and week time axis: one column per day, 1 px per minute, scrolling vertically.
/// With [onItem] each block is a button (the day view). With [onDay] each whole column is
/// one button and blocks take no taps (the week view, where blocks are too narrow).
class CalendarTimeGrid extends StatefulWidget {
  const CalendarTimeGrid({
    super.key,
    required this.days,
    required this.items,
    required this.clock,
    required this.initialOffset,
    this.onItem,
    this.onDay,
    this.onScroll,
  });
  final List<DateTime> days;
  final List<Item> items;
  final DateTime Function() clock;
  final double initialOffset;
  final ValueChanged<Item>? onItem;
  final ValueChanged<DateTime>? onDay;

  /// Reports the scroll position so the next period can open at the same hours.
  final ValueChanged<double>? onScroll;

  @override
  State<CalendarTimeGrid> createState() => _CalendarTimeGridState();
}

class _CalendarTimeGridState extends State<CalendarTimeGrid> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: widget.initialOffset,
  )..addListener(() => widget.onScroll?.call(_scroll.offset));
  Timer? _tick;

  bool get _showsToday {
    final now = widget.clock();
    return widget.days.contains(DateTime(now.year, now.month, now.day));
  }

  @override
  void initState() {
    super.initState();
    // The now line moves each minute, and only today's column has one.
    if (_showsToday) {
      _tick = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const top = CalendarTokens.gridTop, hour = CalendarTokens.hourHeight;
    const height = top + _dayMinutes + CalendarTokens.gridBottom;
    return SingleChildScrollView(
      key: const ValueKey('time-grid'),
      controller: _scroll,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const left = CalendarTokens.hourColumn;
          final column = (constraints.maxWidth - left) / widget.days.length;
          final now = widget.clock();
          return SizedBox(
            key: const ValueKey('time-grid-canvas'),
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var h = 0; h <= 24; h++) _hourLine(h, top + h * hour),
                for (var d = 0; d < widget.days.length; d++) ...[
                  if (widget.days.length > 1)
                    Positioned(
                      left: left + d * column,
                      top: top,
                      width: 1,
                      height: _dayMinutes.toDouble(),
                      child: const ColoredBox(color: Tokens.line),
                    ),
                  for (final block in layoutDay(widget.items, widget.days[d]))
                    _block(block, left + d * column, column),
                  if (widget.onDay != null)
                    _dayTarget(widget.days[d], left + d * column, column),
                  if (DateTime(now.year, now.month, now.day) == widget.days[d])
                    Positioned(
                      left: left + d * column,
                      width: column,
                      top: top + now.hour * hour + now.minute - 4,
                      height: 8,
                      child: const _NowLine(),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _hourLine(int h, double y) => Positioned(
    left: 0,
    right: 0,
    top: y - 9,
    height: 18,
    child: Row(
      children: [
        SizedBox(
          width: CalendarTokens.hourColumn,
          child: h < 24
              ? Text(
                  clock(DateTime(2000, 1, 1, h)),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Tokens.muted,
                  ),
                )
              : null,
        ),
        const Expanded(child: Divider(height: 1, color: Tokens.line)),
      ],
    ),
  );

  Widget _block(TimedBlock b, double dayLeft, double dayWidth) {
    final width = dayWidth / b.columns;
    final item = b.item;
    final detailed = widget.onItem != null;
    final style = TextStyle(
      fontSize: 12,
      height: 1.4,
      color: item.done ? Tokens.muted : Tokens.text,
    );
    final title = Text(
      item.title,
      maxLines: detailed ? null : 1,
      softWrap: detailed,
      overflow: detailed ? TextOverflow.clip : TextOverflow.ellipsis,
      style: style.copyWith(fontWeight: FontWeight.w600),
    );
    // Lines that do not fit the block are clipped; a short block shows its title only.
    final lines = detailed
        ? SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                Text(
                  blockTime(item),
                  style: style.copyWith(color: Tokens.muted),
                ),
                if (item.location.isNotEmpty)
                  Text(
                    item.location,
                    style: style.copyWith(color: Tokens.muted),
                  ),
              ],
            ),
          )
        : title;
    final face = Container(
      key: ValueKey('block-${item.id}'),
      padding: EdgeInsets.fromLTRB(detailed ? 4 : 3, 4, detailed ? 4 : 2, 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          itemColour(item.color).withValues(alpha: .28),
          Tokens.panel,
        ),
        border: Border(
          left: BorderSide(width: 2, color: itemColour(item.color)),
        ),
      ),
      clipBehavior: Clip.hardEdge,
      child: lines,
    );
    return Positioned(
      left: dayLeft + b.column * width + 1,
      width: width - 2,
      top: CalendarTokens.gridTop + b.start,
      height: (b.drawnEnd - b.start).toDouble(),
      child: detailed
          ? Semantics(
              button: true,
              label: '${blockTime(item)}, ${item.title}',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => widget.onItem!(item),
                child: face,
              ),
            )
          : IgnorePointer(child: ExcludeSemantics(child: face)),
    );
  }

  Widget _dayTarget(DateTime day, double left, double width) {
    final titles = [
      for (final item in widget.items)
        if (item.occursOn(day)) item.title,
    ];
    final count = titles.length;
    return Positioned(
      key: ValueKey('week-day-${isoDate(day)}'),
      left: left,
      width: width,
      top: 0,
      bottom: 0,
      child: Semantics(
        button: true,
        label:
            '${dayName(day)} ${day.day} ${shortMonth(day.month)}, '
            '$count ${count == 1 ? 'item' : 'items'}'
            '${titles.isEmpty ? '' : ', ${titles.join(', ')}'}',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => widget.onDay!(day),
        ),
      ),
    );
  }
}

/// The current minute: a 1 px Text line with an 8 px square at its left end. Neutral,
/// because Signal red has no "now" use.
class _NowLine extends StatelessWidget {
  const _NowLine();

  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      Positioned(
        key: ValueKey('now-line'),
        left: 0,
        right: 0,
        top: 4,
        height: 1,
        child: ColoredBox(color: Tokens.text),
      ),
      Positioned(
        left: 0,
        top: 0,
        width: 8,
        height: 8,
        child: ColoredBox(color: Tokens.text),
      ),
    ],
  );
}
