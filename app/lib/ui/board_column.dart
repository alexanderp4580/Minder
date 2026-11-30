import 'package:flutter/material.dart';

import '../domain/board.dart';
import '../domain/item.dart';
import 'board_task_card.dart';
import 'tokens.dart';

String _emptyText(ItemStatus status) => switch (status) {
  ItemStatus.open => 'Nothing to pick up. Add a task above or tell Minder.',
  ItemStatus.inProgress => 'Nothing in progress.',
  _ => 'Nothing done in the last 14 days.',
};

/// What the column leaves out, so the owner is not left guessing.
String? _footerText(ItemStatus status) => switch (status) {
  ItemStatus.open => 'Tasks with a date are on the Calendar.',
  ItemStatus.done => 'Done tasks older than 14 days are not shown.',
  _ => null,
};

const _muted = TextStyle(color: Tokens.muted, fontSize: 12);

/// One column: an optional heading, [top] above the cards (the Add row), the cards and a footnote.
class BoardColumn extends StatelessWidget {
  const BoardColumn({
    super.key,
    required this.status,
    required this.items,
    required this.showHeading,
    required this.busy,
    required this.loading,
    required this.onRefresh,
    required this.onOpen,
    required this.onMove,
    this.top,
  });
  final ItemStatus status;
  final List<Item> items;
  final bool showHeading;
  final Set<String> busy;
  final bool loading;
  final Future<void> Function() onRefresh;
  final ValueChanged<Item> onOpen;
  final void Function(Item item, ItemStatus to) onMove;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final footer = _footerText(status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeading) _heading(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: Tokens.sectionGap),
              children: [
                ?top,
                if (items.isEmpty && !loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      _emptyText(status),
                      style: const TextStyle(color: Tokens.muted),
                    ),
                  ),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Tokens.gap),
                    child: BoardTaskCard(
                      item: item,
                      busy: busy.contains(item.id),
                      onOpen: () => onOpen(item),
                      onMove: (to) => onMove(item, to),
                    ),
                  ),
                if (footer != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(footer, style: _muted),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _heading() => Padding(
    padding: const EdgeInsets.only(bottom: Tokens.gap),
    child: Row(
      children: [
        Text(
          status.column.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            letterSpacing: 1,
            fontWeight: FontWeight.w600,
            color: Tokens.muted,
          ),
        ),
        const SizedBox(width: 8),
        Text('${items.length}', style: _muted),
      ],
    ),
  );
}
