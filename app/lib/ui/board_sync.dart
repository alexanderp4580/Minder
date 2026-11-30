import 'dart:async';

import 'package:flutter/widgets.dart';

import '../application/board_controller.dart';

/// Keeps the board current without the owner reopening the tab: it refreshes when chat gets a
/// new entry (a task the agent created or moved) and when the app returns to the foreground.
/// [cursor] reads the latest chat entry cursor.
class BoardSync with WidgetsBindingObserver {
  BoardSync({required this.chat, required this.cursor, required this.board})
    : _last = cursor() {
    chat.addListener(_chatChanged);
    WidgetsBinding.instance.addObserver(this);
  }
  final Listenable chat;
  final int Function() cursor;
  final BoardController board;
  int _last;

  void _chatChanged() {
    final now = cursor();
    if (now == _last) return;
    _last = now;
    unawaited(board.refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(board.refresh());
  }

  void dispose() {
    chat.removeListener(_chatChanged);
    WidgetsBinding.instance.removeObserver(this);
  }
}
