import 'package:flutter/material.dart';

import 'composer_field.dart';
import 'tokens.dart';

/// The Add a task row: the shared composer field and an Add button.
class BoardAddRow extends StatefulWidget {
  const BoardAddRow({super.key, required this.adding, required this.onAdd});
  final bool adding;

  /// Adds the task and says whether it worked. The text clears only when it did.
  final Future<bool> Function(String title) onAdd;

  @override
  State<BoardAddRow> createState() => _BoardAddRowState();
}

class _BoardAddRowState extends State<BoardAddRow> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (await widget.onAdd(_text.text) && mounted) _text.clear();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Tokens.gap),
    child: Row(
      children: [
        Expanded(
          child: ComposerField(
            key: const ValueKey('add-task'),
            controller: _text,
            hint: 'Add a task',
            maxLines: 1,
            maxLength: 200,
            readOnly: widget.adding,
            keepFocusOnSubmit: true,
            onSubmitted: _submit,
          ),
        ),
        const SizedBox(width: Tokens.gap),
        FilledButton(
          key: const ValueKey('add-task-button'),
          onPressed: widget.adding ? null : _submit,
          child: const Text('Add'),
        ),
      ],
    ),
  );
}
