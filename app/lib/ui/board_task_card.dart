import 'package:flutter/material.dart';

import '../domain/item.dart';
import 'format.dart';
import 'item_colours.dart';
import 'tokens.dart';

/// The column a task moves to when its card button is pressed, and that button's label.
({ItemStatus to, String label}) forwardMove(ItemStatus status) =>
    switch (status) {
      ItemStatus.open => (to: ItemStatus.inProgress, label: 'Start'),
      ItemStatus.inProgress => (to: ItemStatus.done, label: 'Done'),
      ItemStatus.done ||
      ItemStatus.cancelled => (to: ItemStatus.open, label: 'Reopen'),
    };

/// One task on the board: a colour stripe, the title, a few facts and one forward button.
class BoardTaskCard extends StatelessWidget {
  const BoardTaskCard({
    super.key,
    required this.item,
    required this.busy,
    required this.onOpen,
    required this.onMove,
  });
  final Item item;
  final bool busy;
  final VoidCallback onOpen;
  final ValueChanged<ItemStatus> onMove;

  @override
  Widget build(BuildContext context) {
    final done = item.status == ItemStatus.done;
    final move = forwardMove(item.status);
    final facts = <Widget>[
      if (item.priority > 0) Text('Priority ${item.priority}'),
      if (item.list.isNotEmpty) Text(item.list),
      if (item.remindAt != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.notifications_none, size: 14),
            const SizedBox(width: 4),
            Text(dateTime(item.remindAt!)),
          ],
        ),
    ];
    // A Material, so the tap ink shows over the panel; the colour stripe is its left border.
    return Material(
      key: ValueKey('stripe-${item.id}'),
      color: Tokens.panel,
      shape: Border(
        top: const BorderSide(color: Tokens.line),
        right: const BorderSide(color: Tokens.line),
        bottom: const BorderSide(color: Tokens.line),
        left: BorderSide(color: itemColour(item.color), width: 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            key: ValueKey('open-${item.id}'),
            button: true,
            hint: 'Opens task details',
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: done ? Tokens.muted : Tokens.text,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    if (facts.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      DefaultTextStyle.merge(
                        style: const TextStyle(
                          fontSize: 12,
                          color: Tokens.muted,
                        ),
                        child: IconTheme.merge(
                          data: const IconThemeData(color: Tokens.muted),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: facts,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 12, 10),
            child: Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                key: ValueKey('move-${item.id}'),
                onPressed: busy ? null : () => onMove(move.to),
                child: Text(move.label),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
