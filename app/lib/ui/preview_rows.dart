import '../domain/booking_details.dart';
import '../domain/entry.dart';
import '../domain/item.dart';
import '../domain/wire_value.dart';
import 'format.dart';

/// One row of a preview card.
class PreviewRow {
  const PreviewRow(
    this.label, {
    this.oldValue = '',
    this.newValue = '',
    this.bullets = const [],
  });
  final String label, oldValue, newValue;
  final List<String> bullets;
}

const _timeFields = {'start_at', 'end_at', 'due_at', 'remind_at'};

String? _newValue(Change change, String name) {
  for (final field in change.fields) {
    if (field.name == name && field.newValue.isNotEmpty) return field.newValue;
  }
  return null;
}

/// The rows a preview card shows, in the server's field order.
List<PreviewRow> previewRows(Change change) {
  final itemZone = _newValue(change, 'timezone');
  final startZone = _newValue(change, 'start_timezone') ?? itemZone;
  final zones = {
    'start_at': startZone,
    'end_at': _newValue(change, 'end_timezone') ?? startZone,
    'due_at': itemZone,
    'remind_at': itemZone,
  };
  final names = change.fields.map((field) => field.name).toSet();
  return [
    for (final field in change.fields)
      if (!_hideField(field, change, names))
        if (field.name == 'notes')
          ..._noteRows(field, change, names)
        else
          PreviewRow(
            _label(field.name, change),
            oldValue: _showValue(field.name, field.oldValue, zones),
            newValue: field.newValue.isEmpty
                ? 'None'
                : _showValue(field.name, field.newValue, zones),
          ),
  ];
}

bool _hideField(FieldChange field, Change change, Set<String> names) =>
    switch (field.name) {
      'title' => field.oldValue.isEmpty,
      'start_timezone' => names.contains('start_at'),
      'end_timezone' => names.contains('end_at'),
      'timezone' => _timeFields.any(names.contains),
      'status' =>
        field.oldValue.isEmpty && field.newValue == ItemStatus.open.wire,
      'date_end' || 'location_kind' => true,
      'reminders' => change.reminderChoices.isNotEmpty,
      _ => false,
    };

String _showValue(String name, String raw, Map<String, String?> zones) {
  if (raw.isEmpty) return '';
  switch (name) {
    case 'duration_minutes':
      final minutes = int.tryParse(raw);
      return minutes == null ? raw : durationText(minutes);
    case 'kind':
      final kind = fromWire(ItemKind.values, raw);
      return kind == null ? raw : kindLabel(kind);
    case 'color':
      return raw[0].toUpperCase() + raw.substring(1);
    case 'phone':
    case 'email':
    case 'website':
    case 'booking_reference':
    case 'details':
      return raw;
  }
  final text = fieldValue(raw);
  final zone = zones[name];
  return zone == null ? text : '$text ($zone)';
}

String _label(String name, Change change) {
  if ((name == 'start_at' || name == 'start_date') &&
      fromWire(ItemKind.values, _newValue(change, 'kind')) == ItemKind.task) {
    return 'Scheduled';
  }
  if (name == 'location' &&
      fromWire(LocationKind.values, _newValue(change, 'location_kind')) ==
          LocationKind.address) {
    return 'Address';
  }
  if (name == 'end_date' &&
      fromWire(DateEnd.values, _newValue(change, 'date_end')) ==
          DateEnd.checkout) {
    return 'Checkout';
  }
  return fieldLabel(name);
}

List<PreviewRow> _noteRows(
  FieldChange field,
  Change change,
  Set<String> names,
) {
  final details = BookingDetails.fromNotes(
    phone: _newValue(change, 'phone') ?? '',
    email: _newValue(change, 'email') ?? '',
    website: _newValue(change, 'website') ?? '',
    reference: _newValue(change, 'booking_reference') ?? '',
    notes: field.newValue,
  );
  return [
    for (final contact in {
      'phone': details.phone,
      'email': details.email,
      'website': details.website,
      'booking_reference': details.reference,
    }.entries)
      if (contact.value.isNotEmpty && !names.contains(contact.key))
        PreviewRow(fieldLabel(contact.key), newValue: contact.value),
    if (details.notes.isNotEmpty)
      PreviewRow('Notes', bullets: noteLines(details.notes))
    else if (field.newValue.isEmpty)
      const PreviewRow('Notes', newValue: 'None'),
  ];
}
