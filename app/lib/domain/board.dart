import 'item.dart';
import 'item_repository.dart';

/// The Kanban board: tasks without a date, grouped by status.
class Board {
  const Board({
    this.open = const [],
    this.inProgress = const [],
    this.done = const [],
  });
  final List<Item> open, inProgress, done;
  bool get isEmpty => open.isEmpty && inProgress.isEmpty && done.isEmpty;
}

/// The statuses a board task can take, in column order.
const boardStatuses = [ItemStatus.open, ItemStatus.inProgress, ItemStatus.done];

/// The column name the owner reads for a board status.
extension BoardColumnName on ItemStatus {
  String get column => switch (this) {
    ItemStatus.open => 'To pick up',
    ItemStatus.inProgress => 'In progress',
    ItemStatus.done => 'Done',
    ItemStatus.cancelled => 'Cancelled',
  };
}

abstract interface class BoardRepository implements ItemDeletion {
  Future<Board> board();

  /// Adds an open task with no date.
  Future<Item> addTask(String title);

  /// Moves [item] to [status]. The server checks the item's version. [completedAt] is sent
  /// only to put a task back in Done with the completion time it had.
  Future<Item> moveTask(Item item, ItemStatus status, {DateTime? completedAt});

  /// Changes the title, notes or priority of [item]; an omitted field stays. An empty
  /// [notes] or a zero [priority] clears it.
  Future<Item> editTask(
    Item item, {
    String? title,
    String? notes,
    int? priority,
  });
}
