import 'package:flutter/material.dart';

import '../application/board_controller.dart';
import '../domain/board.dart';
import '../domain/item.dart';
import '../domain/link_launcher.dart';
import 'board_add_row.dart';
import 'board_banner.dart';
import 'board_column.dart';
import 'board_edit_dialog.dart';
import 'board_layouts.dart';
import 'board_task_sheet.dart';
import 'bottom_nav.dart';
import 'item_delete_dialog.dart';
import 'orbital_background.dart';
import 'screen_header.dart';
import 'tokens.dart';

/// The Board: tasks without a date in three columns. It owns the Undo bar and the choice
/// between the phone and wide layouts; the layouts, columns and rows are their own widgets.
class BoardScreen extends StatefulWidget {
  const BoardScreen({
    super.key,
    required this.controller,
    required this.onSelect,
    this.linkLauncher,
  });
  final BoardController controller;
  final ValueChanged<NavDestination> onSelect;
  final LinkLauncher? linkLauncher;
  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  BoardController get c => widget.controller;
  late ScaffoldMessengerState _messenger;

  /// The column the phone layout shows. It survives a switch to the wide layout and back.
  int _index = 0;
  BoardMove? _announced;

  @override
  void initState() {
    super.initState();
    // A move made before this screen opened was announced where it happened.
    _announced = c.lastMove;
    c.addListener(_changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    c.removeListener(_changed);
    c.dismissMove();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    final move = c.lastMove;
    if (move == null || identical(move, _announced)) return;
    _announced = move;
    _messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Moved to ${move.to.column}'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(label: 'Undo', onPressed: c.undoMove),
        ),
      );
  }

  /// Leaving the Board ends the chance to undo. The messenger belongs to the app, so without
  /// this the Undo bar would stay over the next tab.
  void _leave() {
    c.dismissMove();
    _messenger.clearSnackBars();
  }

  List<Item> _items(ItemStatus status) => switch (status) {
    ItemStatus.open => c.board.open,
    ItemStatus.inProgress => c.board.inProgress,
    ItemStatus.done || ItemStatus.cancelled => c.board.done,
  };

  /// The newest copy of a task, so a reload while a sheet is open does not turn a tap into a
  /// version conflict.
  Item _latest(Item item) {
    for (final status in boardStatuses) {
      for (final candidate in _items(status)) {
        if (candidate.id == item.id) return candidate;
      }
    }
    return item;
  }

  void _open(Item item) => showBoardTaskSheet(
    context,
    item: item,
    launcher: widget.linkLauncher,
    onMove: (status) => c.move(_latest(item), status),
    onEdit: () => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BoardEditDialog(
        item: _latest(item),
        onSave: (changes) => c.edit(
          _latest(item),
          title: changes.title,
          notes: changes.notes,
          priority: changes.priority,
        ),
      ),
    ),
    onDelete: () => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ItemDeleteDialog(deletion: c, item: item),
    ),
  );

  Widget _column(ItemStatus status, {required bool showHeading}) => BoardColumn(
    key: ValueKey('column-${status.wire}'),
    status: status,
    items: _items(status),
    showHeading: showHeading,
    busy: c.busy,
    loading: c.loading,
    onRefresh: c.load,
    onOpen: _open,
    onMove: c.move,
    top: status == ItemStatus.open
        ? BoardAddRow(adding: c.adding, onAdd: c.add)
        : null,
  );

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _leave();
    },
    child: Scaffold(
      bottomNavigationBar: BottomNav(
        current: NavDestination.board,
        onSelect: (destination) {
          _leave();
          widget.onSelect(destination);
        },
      ),
      body: OrbitalBackground(
        scene: OrbitScene.calendar,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                children: [
                  const ScreenHeader(title: 'BOARD'),
                  if (c.loading)
                    const LinearProgressIndicator(minHeight: 2)
                  else
                    const SizedBox(height: 2),
                  Expanded(child: _body()),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _body() => Padding(
    padding: const EdgeInsets.fromLTRB(
      Tokens.relatedGap,
      Tokens.relatedGap,
      Tokens.relatedGap,
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.error != null)
          BoardBanner(message: c.error!, onRetry: c.canRetry ? c.load : null),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) =>
                constraints.maxWidth >= wideBoardWidth
                ? BoardWide(column: _column)
                : BoardNarrow(
                    initialIndex: _index,
                    onIndexChanged: (n) => _index = n,
                    counts: {
                      for (final s in boardStatuses) s: _items(s).length,
                    },
                    column: _column,
                  ),
          ),
        ),
      ],
    ),
  );
}
