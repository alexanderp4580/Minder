import 'package:flutter/material.dart';

import '../domain/board.dart';
import '../domain/item.dart';
import 'board_tabs.dart';
import 'tokens.dart';

/// Builds one column. [showHeading] is true in the wide layout, where tabs do not name it.
typedef BoardColumnBuilder = Widget Function(
  ItemStatus status, {
  required bool showHeading,
});

/// Width from which the three columns sit side by side.
const wideBoardWidth = 720.0;

/// Phone layout: tabs over one swipeable column. It owns its page controller, so leaving this
/// layout releases it, and [initialIndex] reopens the column the owner was on.
class BoardNarrow extends StatefulWidget {
  const BoardNarrow({
    super.key,
    required this.initialIndex,
    required this.onIndexChanged,
    required this.counts,
    required this.column,
  });
  final int initialIndex;
  final ValueChanged<int> onIndexChanged;
  final Map<ItemStatus, int> counts;
  final BoardColumnBuilder column;

  @override
  State<BoardNarrow> createState() => _BoardNarrowState();
}

class _BoardNarrowState extends State<BoardNarrow> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      BoardTabs(
        counts: widget.counts,
        selected: _index,
        onSelect: (n) => _pages.animateToPage(
          n,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        ),
      ),
      const SizedBox(height: Tokens.gap),
      Expanded(
        child: PageView(
          controller: _pages,
          onPageChanged: (n) {
            setState(() => _index = n);
            widget.onIndexChanged(n);
          },
          children: [
            for (final status in boardStatuses)
              widget.column(status, showHeading: false),
          ],
        ),
      ),
    ],
  );
}

/// Wide layout: the three columns side by side, each with its own heading.
class BoardWide extends StatelessWidget {
  const BoardWide({super.key, required this.column});
  final BoardColumnBuilder column;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final status in boardStatuses)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: Tokens.relatedGap),
            child: column(status, showHeading: true),
          ),
        ),
    ],
  );
}
