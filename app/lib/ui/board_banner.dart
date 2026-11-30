import 'package:flutter/material.dart';

import 'tokens.dart';

/// A board message. [onRetry] is set only when repeating the failed work is possible.
class BoardBanner extends StatelessWidget {
  const BoardBanner({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: Tokens.gap),
    padding: EdgeInsets.fromLTRB(16, 4, onRetry == null ? 16 : 8, 4),
    constraints: const BoxConstraints(minHeight: Tokens.minTarget),
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(
      color: Tokens.panel,
      border: Border.all(color: Tokens.alert),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(message, style: const TextStyle(color: Tokens.alert)),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
