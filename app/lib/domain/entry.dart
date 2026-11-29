import 'capture.dart';
import 'item.dart';
import 'wire_value.dart';

/// The kinds of chat entry the server sends.
enum EntryKind implements WireValue {
  user('user'),
  minder('minder'),
  preview('preview'),
  result('result'),
  error('error'),
  reminder('reminder'),
  question('question'),
  capture('capture');

  const EntryKind(this.wire);
  @override
  final String wire;
}

enum ChangeState implements WireValue {
  pending('pending'),
  confirmed('confirmed'),
  discarded('discarded'),
  failed('failed');

  const ChangeState(this.wire);
  @override
  final String wire;
}

/// What a proposed change does.
enum ChangeAction implements WireValue {
  createItem('create_item'),
  updateItem('update_item'),
  completeItem('complete_item'),
  cancelItem('cancel_item'),
  deleteItem('delete_item'),
  deleteCapture('delete_capture'),
  createProfile('create_profile'),
  updateProfile('update_profile');

  const ChangeAction(this.wire);
  @override
  final String wire;

  /// Creates or updates an item, so the preview can pick its colour.
  bool get editsItem => this == createItem || this == updateItem;
}

/// What happened to one reminder firing, as far as its card cares.
enum ReminderState {
  active,

  /// A newer firing of the same item replaced it.
  superseded,
  cancelled,

  /// Done, snoozed or acknowledged.
  handled,
}

/// One field of a proposed change. [oldValue] is empty for a new value.
class FieldChange {
  const FieldChange({
    required this.name,
    this.oldValue = '',
    this.newValue = '',
  });

  final String name, oldValue, newValue;
}

/// A change the assistant proposed, or the result of one.
class Change {
  const Change({
    required this.id,
    required this.action,
    required this.itemTitle,
    required this.fields,
    required this.state,
    this.undoId,
    this.color,
    this.reminderOffsets = const [],
    this.reminderChoices = const [],
    this.removedEntryIds = const [],
  });

  final String id, itemTitle;

  /// Null for an action this client does not know.
  final ChangeAction? action;

  /// The proposed item colour, when the change creates or updates an item.
  final ItemColor? color;
  final List<FieldChange> fields;
  final ChangeState state;
  final String? undoId;

  /// Minutes before the start or deadline; [reminderChoices] lists what can be picked.
  final List<int> reminderOffsets, reminderChoices;

  /// Chat entries a delete took away; the chat drops them.
  final List<String> removedEntryIds;
}

/// One firing of a reminder. [state] is active until you act on it.
class ReminderInfo {
  const ReminderInfo({required this.id, required this.state});

  final String id;
  final ReminderState state;
  bool get active => state == ReminderState.active;
}

class Entry {
  const Entry({
    required this.id,
    required this.cursor,
    required this.kind,
    required this.text,
    required this.createdAt,
    this.change,
    this.capture,
    this.captureId = '',
    this.reminder,
    this.costEur = 0,
    this.options = const [],
  });

  final String id, text;

  /// Null for a kind this client does not know.
  final EntryKind? kind;
  final int cursor;
  final DateTime createdAt;
  final Capture? capture;
  final String captureId;
  final Change? change;
  final ReminderInfo? reminder;
  final double costEur;

  /// Quick replies the server computed for this entry. Only a place-lookup offer has them.
  final List<String> options;
}
