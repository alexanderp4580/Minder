import 'package:flutter/material.dart';

import '../domain/item.dart';
import 'tokens.dart';

/// The fields the owner changed. A null field stays as it is.
typedef TaskChanges = ({String? title, String? notes, int? priority});

/// Edits a task's title, notes and priority. [onSave] gets only what changed.
class BoardEditDialog extends StatefulWidget {
  const BoardEditDialog({super.key, required this.item, required this.onSave});
  final Item item;
  final Future<bool> Function(TaskChanges changes) onSave;

  @override
  State<BoardEditDialog> createState() => _BoardEditDialogState();
}

class _BoardEditDialogState extends State<BoardEditDialog> {
  late final _title = TextEditingController(text: widget.item.title);
  late final _notes = TextEditingController(text: widget.item.notes);
  late int _priority = widget.item.priority;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _valid => _title.text.trim().isNotEmpty;
  bool get _changed =>
      _title.text.trim() != widget.item.title ||
      _notes.text != widget.item.notes ||
      _priority != widget.item.priority;

  Future<void> _save() async {
    final title = _title.text.trim(), notes = _notes.text;
    setState(() => _saving = true);
    final ok = await widget.onSave((
      title: title == widget.item.title ? null : title,
      notes: notes == widget.item.notes ? null : notes,
      priority: _priority == widget.item.priority ? null : _priority,
    ));
    if (!mounted) return;
    // On failure the board shows the message; the dialog closes either way.
    Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit task'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('edit-title'),
              controller: _title,
              maxLength: 200,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => null,
              style: const TextStyle(color: Tokens.text),
              cursorColor: Tokens.text,
              decoration: const InputDecoration(labelText: 'Title'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Tokens.relatedGap),
            TextField(
              key: const ValueKey('edit-notes'),
              controller: _notes,
              minLines: 3,
              maxLines: 6,
              maxLength: 4000,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => null,
              style: const TextStyle(color: Tokens.text),
              cursorColor: Tokens.text,
              decoration: const InputDecoration(labelText: 'Notes'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Tokens.relatedGap),
            DropdownButtonFormField<int>(
              key: const ValueKey('edit-priority'),
              initialValue: _priority,
              decoration: const InputDecoration(labelText: 'Priority'),
              dropdownColor: Tokens.panel,
              items: [
                const DropdownMenuItem(value: 0, child: Text('None')),
                for (var p = 1; p <= 5; p++)
                  DropdownMenuItem(
                    value: p,
                    child: Text(p == 1 ? '1 (highest)' : '$p'),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _priority = value ?? 0),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        key: const ValueKey('edit-cancel'),
        onPressed: _saving ? null : () => Navigator.of(context).pop(false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const ValueKey('edit-save'),
        onPressed: _valid && _changed && !_saving ? _save : null,
        child: const Text('Save'),
      ),
    ],
  );
}
