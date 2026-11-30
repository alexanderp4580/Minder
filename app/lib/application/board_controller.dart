import 'package:flutter/foundation.dart';

import '../domain/board.dart';
import '../domain/entry.dart';
import '../domain/failure.dart';
import '../domain/item.dart';
import '../domain/item_repository.dart';

/// A finished move, kept so the owner can undo it.
class BoardMove {
  const BoardMove({
    required this.item,
    required this.from,
    required this.to,
    this.previousCompletedAt,
  });

  /// The task as the server returned it after the move.
  final Item item;
  final ItemStatus from, to;

  /// When the task had been finished before this move, so Undo can put it back there.
  final DateTime? previousCompletedAt;
}

class BoardController extends ChangeNotifier implements ItemDeletion {
  BoardController(this._repository);
  final BoardRepository _repository;
  Board board = const Board();
  bool loading = false, adding = false;
  String? error;

  /// True when [error] came from a failed load, which Retry can repeat.
  bool get canRetry => error != null && _loadFailed;
  bool _loadFailed = false;
  BoardMove? lastMove;
  final _busy = <String>{};
  bool _disposed = false;
  bool _loaded = false;
  int _request = 0;
  int _loads = 0;

  /// Tasks whose move is running.
  Set<String> get busy => Set.unmodifiable(_busy);

  String _message(Object e) => e is RepositoryFailure
      ? e.message
      : 'Check your connection. Then try again.';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (_disposed) return;
    final request = ++_request;
    _loads++;
    loading = true;
    error = null;
    _loadFailed = false;
    _notify();
    try {
      final loaded = await _repository.board();
      if (!_disposed && request == _request) {
        board = loaded;
        _loaded = true;
      }
    } catch (e) {
      if (!_disposed && request == _request) {
        error = _message(e);
        _loadFailed = true;
      }
    }
    // A newer reload may have replaced this result. Loading ends with the last load in flight.
    _loads--;
    loading = _loads > 0;
    _notify();
  }

  Future<void> move(Item item, ItemStatus status) =>
      _move(item, status, remember: true);

  Future<void> _move(
    Item item,
    ItemStatus status, {
    required bool remember,
    DateTime? completedAt,
  }) async {
    if (_busy.contains(item.id)) return;
    _busy.add(item.id);
    error = null;
    _loadFailed = false;
    _notify();
    try {
      final moved = await _repository.moveTask(
        item,
        status,
        completedAt: completedAt,
      );
      if (remember) {
        lastMove = BoardMove(
          item: moved,
          from: item.status,
          to: status,
          previousCompletedAt: item.completedAt,
        );
      }
      await _reload();
    } on RepositoryFailure catch (e) {
      lastMove = null;
      error = e.conflict
          ? 'This task changed. The board is updated.'
          : e.message;
      // The server answered, so the card may be stale. A dropped connection tells us nothing.
      if (!e.transport) await _reload();
    } catch (e) {
      lastMove = null;
      error = _message(e);
    }
    _busy.remove(item.id);
    _notify();
  }

  /// Forgets the last move, so no screen offers its Undo any more.
  void dismissMove() => lastMove = null;

  /// Moves the last moved task back to where it was.
  Future<void> undoMove() async {
    final move = lastMove;
    if (move == null) return;
    lastMove = null;
    // Undoing a move out of Done puts the task back with the time it was finished.
    await _move(
      move.item,
      move.from,
      remember: false,
      completedAt: move.from == ItemStatus.done
          ? move.previousCompletedAt
          : null,
    );
  }

  Future<bool> add(String title) async {
    final text = title.trim();
    if (text.isEmpty || adding) return false;
    adding = true;
    error = null;
    _loadFailed = false;
    _notify();
    var ok = false;
    try {
      await _repository.addTask(text);
      ok = true;
    } catch (e) {
      error = _message(e);
    }
    adding = false;
    if (ok) await _reload();
    _notify();
    return ok;
  }

  /// Saves a change to a task's title, notes or priority. Returns whether it was saved.
  Future<bool> edit(
    Item item, {
    String? title,
    String? notes,
    int? priority,
  }) async {
    if (_busy.contains(item.id)) return false;
    _busy.add(item.id);
    error = null;
    _loadFailed = false;
    _notify();
    var ok = false;
    try {
      await _repository.editTask(
        item,
        title: title,
        notes: notes,
        priority: priority,
      );
      ok = true;
      await _reload();
    } on RepositoryFailure catch (e) {
      error = e.conflict
          ? 'This task changed. The board is updated.'
          : e.message;
      if (!e.transport) await _reload();
    } catch (e) {
      error = _message(e);
    }
    _busy.remove(item.id);
    _notify();
    return ok;
  }

  /// Reloads without the loading bar or an error message, for a change made elsewhere such as
  /// chat. It does nothing before the first load.
  Future<void> refresh() async {
    if (!_loaded) return;
    await _reload(quiet: true);
    _notify();
  }

  /// Reloads after an action. It supersedes any older load still in flight.
  Future<void> _reload({bool quiet = false}) async {
    final request = ++_request;
    try {
      final loaded = await _repository.board();
      if (_disposed || request != _request) return;
      board = loaded;
    } catch (e) {
      if (!quiet && !_disposed && request == _request && error == null) {
        error = _message(e);
      }
    }
  }

  @override
  Future<Entry> previewDelete(Item item) => _repository.previewDelete(item);

  @override
  Future<Entry> confirm(String changeId) async {
    final result = await _repository.confirm(changeId);
    await load();
    return result;
  }

  @override
  Future<Entry> discard(String changeId) => _repository.discard(changeId);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
