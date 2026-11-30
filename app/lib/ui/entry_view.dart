import 'package:flutter/material.dart';

import '../application/chat_controller.dart';
import '../domain/chat_repository.dart';
import '../domain/entry.dart';
import '../domain/link_launcher.dart';
import 'format.dart';
import 'chat_markdown.dart';
import 'linked_text.dart';
import 'preview_rows.dart';
import 'tokens.dart';
import 'capture_view.dart';
import 'question_view.dart';
import 'reminder_chips.dart';
import 'item_colours.dart';

const _meta = TextStyle(fontSize: 12, color: Tokens.muted, letterSpacing: 1.2);

/// One chat entry: a sender line, then the message in its box.
class EntryView extends StatelessWidget {
  const EntryView({
    super.key,
    required this.entry,
    required this.controller,
    this.linkLauncher,
  });
  final Entry entry;
  final ChatController controller;
  final LinkLauncher? linkLauncher;

  @override
  Widget build(BuildContext context) {
    final mine = entry.kind == EntryKind.user;
    final boxed = mine || entry.kind == EntryKind.preview || _isOffer(entry);
    final time =
        clock(entry.createdAt.toLocal()) +
        (entry.costEur > 0 ? ' · ${cost(entry.costEur)}' : '');
    final padding = switch ((boxed, mine)) {
      (false, _) => EdgeInsets.zero,
      (true, true) => const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      _ => const EdgeInsets.all(12),
    };
    final background = mine ? Tokens.panel : Tokens.voidColor;
    return Container(
      key: ValueKey(entry.id),
      margin: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Text('${mine ? 'YOU' : 'MINDER'} · $time', style: _meta),
          ),
          const SizedBox(height: 6),
          Container(
            margin: EdgeInsets.only(left: mine ? 44 : 0),
            padding: padding,
            decoration: boxed
                ? BoxDecoration(
                    color: background,
                    border: Border(
                      top: const BorderSide(color: Tokens.edge),
                      right: const BorderSide(color: Tokens.edge),
                      bottom: const BorderSide(color: Tokens.edge),
                      left: switch (entry.change?.color) {
                        final color? => BorderSide(
                          color: itemColour(color),
                          width: 3,
                        ),
                        null => const BorderSide(color: Tokens.edge),
                      },
                    ),
                  )
                : null,
            child: _body(),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final change = entry.change;
    final reminder = entry.reminder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (entry.capture != null && entry.kind == EntryKind.question)
          QuestionView(capture: entry.capture!, chat: controller)
        else if (entry.capture != null)
          CaptureView(
            capture: entry.capture!,
            chat: controller,
            linkLauncher: linkLauncher,
          )
        else if (change != null && entry.kind == EntryKind.preview)
          _Preview(
            change: change,
            controller: controller,
            linkLauncher: linkLauncher,
          )
        else if (_isOffer(entry))
          _Offer(entry: entry, controller: controller)
        else if (entry.kind == EntryKind.minder ||
            entry.kind == EntryKind.result)
          ChatMarkdown(text: entry.text, launcher: linkLauncher)
        else
          Text(
            entry.text,
            style: TextStyle(
              color: entry.kind == EntryKind.error ? Tokens.alert : Tokens.text,
            ),
          ),
        if (reminder != null)
          reminder.active
              ? _ReminderActions(reminder: reminder, controller: controller)
              : Text(_handled(reminder), style: _muted),
        if (entry.kind == EntryKind.result && change?.undoId != null)
          _Action(
            child: OutlinedButton(
              onPressed: controller.acting
                  ? null
                  : () => controller.undo(change!.undoId!),
              child: const Text('Undo'),
            ),
          ),
        if (entry.kind == EntryKind.error && controller.isLatest(entry))
          _Action(
            child: OutlinedButton(
              onPressed: controller.waiting
                  ? null
                  : () => controller.retry(controller.retryText(entry)),
              child: const Text('Retry'),
            ),
          ),
      ],
    );
  }

  String _handled(ReminderInfo r) => switch (r.state) {
    ReminderState.superseded => 'See the latest reminder.',
    ReminderState.cancelled => 'Reminder cancelled.',
    ReminderState.active || ReminderState.handled => 'Reminder handled.',
  };
}

const _muted = TextStyle(color: Tokens.muted);

/// A minder entry with quick replies is a place-lookup offer.
bool _isOffer(Entry entry) =>
    entry.kind == EntryKind.minder && entry.options.length == 2;

/// A button row under a message, aligned left with 12 px above it.
class _Action extends StatelessWidget {
  const _Action({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Align(alignment: Alignment.centerLeft, child: child),
  );
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.change,
    required this.controller,
    this.linkLauncher,
  });
  final LinkLauncher? linkLauncher;
  final Change change;
  final ChatController controller;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'PREVIEW · ${actionLabel(change.action)}',
        style: const TextStyle(
          fontSize: 12,
          color: Tokens.muted,
          letterSpacing: 1,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        change.itemTitle,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      for (final row in previewRows(change))
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: row.bullets.isNotEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${row.label}:', style: _muted),
                    ChatMarkdown(
                      text: [for (final line in row.bullets) '- $line']
                          .join('\n'),
                      launcher: linkLauncher,
                    ),
                  ],
                )
              : Wrap(
                  spacing: 6,
                  children: [
                    Text('${row.label}:', style: _muted),
                    if (row.oldValue.isNotEmpty)
                      Text(
                        row.oldValue,
                        style: const TextStyle(
                          color: Tokens.muted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    if (row.label == 'Details')
                      LinkedText(text: row.newValue, launcher: linkLauncher)
                    else
                      Text(row.newValue),
                  ],
                ),
        ),
      if ((change.action?.editsItem ?? false) &&
          change.state == ChangeState.pending) ...[
        if (!change.fields.any((f) => f.name == 'color'))
          const Text('Colour', style: _muted),
        const SizedBox(height: 8),
        ItemColourPicker(
          selected: change.color,
          onChanged: controller.acting
              ? null
              : (color) => controller.setColor(change.id, color),
        ),
        const SizedBox(height: 16),
      ],
      if (change.reminderChoices.isNotEmpty) ...[
        const SizedBox(height: 4),
        const Text('Remind before', style: _muted),
        const SizedBox(height: 6),
        ReminderChips(
          choices: change.reminderChoices,
          selected: change.reminderOffsets,
          enabled: change.state == ChangeState.pending && !controller.acting,
          onChanged: (offsets) => controller.setReminders(change.id, offsets),
        ),
      ],
      if (change.state == ChangeState.pending)
        _decision()
      else
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.only(top: 12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Tokens.line)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                change.state == ChangeState.confirmed
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
                size: 20,
                color: Tokens.text,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  switch (change.state) {
                    ChangeState.confirmed => 'Confirmed',
                    ChangeState.discarded => 'Discarded',
                    _ => 'Item changed. See the new preview.',
                  },
                  style: const TextStyle(
                    color: Tokens.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  /// Discard, then Confirm last: the primary button sits at the row's bottom right.
  Widget _decision() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      children: [
        Expanded(
          flex: 10,
          child: OutlinedButton(
            onPressed: controller.acting
                ? null
                : () => controller.discard(change.id),
            child: const Text('Discard'),
          ),
        ),
        const SizedBox(width: Tokens.gap),
        Expanded(
          flex: 13,
          child: FilledButton(
            onPressed: controller.acting
                ? null
                : () => controller.confirm(change.id),
            child: const Text('Confirm'),
          ),
        ),
      ],
    ),
  );
}

/// The lookup offer: a card with Skip and Look it up while it is the newest entry. A tap is an
/// ordinary message, so the choice stays in the history.
class _Offer extends StatelessWidget {
  const _Offer({required this.entry, required this.controller});
  final Entry entry;
  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    final busy = controller.waiting || controller.acting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'LOOK UP · ASKS FIRST',
          style: TextStyle(fontSize: 12, color: Tokens.muted, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        ChatMarkdown(text: entry.text),
        if (controller.isLatest(entry))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                  flex: 10,
                  child: OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => controller.send(entry.options[0]),
                    child: Text(entry.options[0]),
                  ),
                ),
                const SizedBox(width: Tokens.gap),
                Expanded(
                  flex: 13,
                  child: FilledButton(
                    onPressed: busy
                        ? null
                        : () => controller.send(entry.options[1]),
                    child: Text(entry.options[1]),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ReminderActions extends StatelessWidget {
  const _ReminderActions({required this.reminder, required this.controller});
  final ReminderInfo reminder;
  final ChatController controller;

  static const _snoozes = [
    (ReminderAction.snooze15, '15 minutes'),
    (ReminderAction.snooze60, '1 hour'),
    (ReminderAction.tonight, 'Tonight'),
    (ReminderAction.tomorrow, 'Tomorrow'),
  ];

  /// Snooze, Open, then Done last: the primary button sits at the row's bottom right.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      children: [
        Expanded(
          flex: 10,
          child: MenuAnchor(
            menuChildren: [
              for (final (action, label) in _snoozes)
                MenuItemButton(
                  onPressed: () => controller.remind(reminder.id, action),
                  child: Text(label),
                ),
            ],
            builder: (context, menu, _) => OutlinedButton(
              onPressed: controller.acting
                  ? null
                  : () {
                      if (menu.isOpen) {
                        menu.close();
                      } else {
                        menu.open();
                      }
                    },
              child: const Text('Snooze'),
            ),
          ),
        ),
        const SizedBox(width: Tokens.gap),
        Expanded(
          flex: 10,
          child: OutlinedButton(
            onPressed: controller.acting
                ? null
                : () => controller.remind(
                    reminder.id,
                    ReminderAction.acknowledge,
                  ),
            child: const Text('Open'),
          ),
        ),
        const SizedBox(width: Tokens.gap),
        Expanded(
          flex: 11,
          child: FilledButton(
            onPressed: controller.acting
                ? null
                : () => controller.remind(reminder.id, ReminderAction.done),
            child: const Text('Done'),
          ),
        ),
      ],
    ),
  );
}
