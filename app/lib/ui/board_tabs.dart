import 'package:flutter/material.dart';

import '../domain/board.dart';
import '../domain/item.dart';
import 'tokens.dart';

/// The column tabs of the narrow board: each column's name and its count.
class BoardTabs extends StatelessWidget {
  const BoardTabs({
    super.key,
    required this.counts,
    required this.selected,
    required this.onSelect,
  });

  /// Task count per status.
  final Map<ItemStatus, int> counts;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var n = 0; n < boardStatuses.length; n++) Expanded(child: _tab(n)),
    ],
  );

  Widget _tab(int n) {
    final status = boardStatuses[n];
    final isSelected = n == selected;
    final count = counts[status] ?? 0;
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: '${status.column}, $count',
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('tab-${status.wire}'),
        onTap: () => onSelect(n),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isSelected ? Tokens.signal : Tokens.line,
                  width: isSelected ? 2 : 1,
                ),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  status.column,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Tokens.text : Tokens.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 16,
                    color: isSelected ? Tokens.text : Tokens.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
