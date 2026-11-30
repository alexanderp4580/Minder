import '../domain/board.dart';
import '../domain/capture.dart';
import '../domain/entry.dart';
import '../domain/item.dart';
import '../domain/push_repository.dart';
import '../domain/wire_value.dart';

Iterable<Map<String, dynamic>> _objects(Object? value) =>
    (value as List<Object?>? ?? const []).cast<Map<String, dynamic>>();

String _text(Object? value) => value as String? ?? '';
int _integer(Object? value) => (value as num?)?.toInt() ?? 0;

FieldChange fieldChangeFromJson(Map<String, dynamic> j) => FieldChange(
  name: j['name'] as String,
  oldValue: _text(j['old']),
  newValue: _text(j['new']),
);

Change changeFromJson(Map<String, dynamic> j) => Change(
  id: _text(j['id']),
  action: fromWire(ChangeAction.values, j['action'] as String?),
  itemTitle: _text(j['item_title']),
  fields: [
    for (final f in j['fields'] as List? ?? [])
      fieldChangeFromJson(f as Map<String, dynamic>),
  ],
  state:
      fromWire(ChangeState.values, j['state'] as String?) ?? ChangeState.failed,
  undoId: j['undo_id'] as String?,
  color: fromWire(ItemColor.values, j['color'] as String?),
  reminderOffsets: [
    for (final m in j['reminder_offsets_minutes'] as List? ?? []) m as int,
  ],
  reminderChoices: [
    for (final m in j['reminder_choices_minutes'] as List? ?? []) m as int,
  ],
  removedEntryIds: [
    for (final id in j['removed_entry_ids'] as List? ?? []) id as String,
  ],
);

/// A closed firing keeps the action that closed it (done, a snooze, ack); the card only
/// needs to know it was handled.
ReminderInfo reminderInfoFromJson(Map<String, dynamic> j) => ReminderInfo(
  id: j['id'] as String,
  state: switch (j['state']) {
    'active' => ReminderState.active,
    'superseded' => ReminderState.superseded,
    'cancelled' => ReminderState.cancelled,
    _ => ReminderState.handled,
  },
);

Entry entryFromJson(Map<String, dynamic> j) => Entry(
  id: j['id'] as String,
  cursor: _integer(j['cursor']),
  kind: fromWire(EntryKind.values, j['kind'] as String?),
  text: _text(j['text']),
  createdAt: DateTime.parse(j['created_at'] as String),
  change: j['change'] == null
      ? null
      : changeFromJson(j['change'] as Map<String, dynamic>),
  reminder: j['reminder'] == null
      ? null
      : reminderInfoFromJson(j['reminder'] as Map<String, dynamic>),
  capture: j['capture'] is Map<String, dynamic>
      ? captureFromJson(j['capture'] as Map<String, dynamic>)
      : null,
  captureId:
      j['capture_id'] as String? ??
      ((j['capture'] as Map<String, dynamic>?)?['id'] as String? ?? ''),
  costEur: (j['cost_eur'] as num?)?.toDouble() ?? 0,
  options: [for (final o in j['options'] as List? ?? []) o as String],
);

Item itemFromJson(Map<String, dynamic> j) {
  DateTime? time(String key) {
    final raw = j[key] as String?;
    if (raw == null || raw.isEmpty) return null;
    final parsed = DateTime.parse(raw);
    return raw.contains('T') ? parsed.toLocal() : parsed;
  }

  return Item(
    id: j['id'] as String,
    title: j['title'] as String,
    // The server validates status; an unknown one shows as open.
    status:
        fromWire(ItemStatus.values, j['status'] as String?) ?? ItemStatus.open,
    startAt: time('start_at'),
    endAt: time('end_at'),
    sourceIds: [for (final id in j['source_ids'] as List? ?? []) id as String],
    startDate: time('start_date'),
    endDate: time('end_date'),
    dueDate: time('due_date'),
    startLocal: _text(j['start_local']),
    endLocal: _text(j['end_local']),
    startTimezone: _text(j['start_timezone']),
    endTimezone: _text(j['end_timezone']),
    dueAt: time('due_at'),
    remindAt: time('remind_at'),
    completedAt: time('completed_at'),
    durationMinutes: _integer(j['duration_minutes']),
    priority: _integer(j['priority']),
    version: _integer(j['version']),
    location: _text(j['location']),
    locationKind: fromWire(LocationKind.values, j['location_kind'] as String?),
    dateEnd: fromWire(DateEnd.values, j['date_end'] as String?),
    color: fromWire(ItemColor.values, j['color'] as String?) ?? ItemColor.slate,
    phone: _text(j['phone']),
    email: _text(j['email']),
    website: _text(j['website']),
    bookingReference: _text(j['booking_reference']),
    details: [
      for (final d in _objects(j['details']))
        Detail(label: d['label'] as String, value: d['value'] as String),
    ],
    list: _text(j['list']),
    repeat: _repeat(j['recurrence'] as Map<String, dynamic>?),
    kind: fromWire(ItemKind.values, j['kind'] as String?),
    notes: _text(j['notes']),
    reminderOffsets: [
      for (final m in j['reminder_offsets_minutes'] as List? ?? [])
        (m as num).toInt(),
    ],
  );
}

String _repeat(Map<String, dynamic>? r) {
  if (r == null) return '';
  final unit = {
    'daily': 'day',
    'weekly': 'week',
    'monthly': 'month',
    'yearly': 'year',
  }[r['every']];
  final n = (r['interval'] as num?)?.toInt() ?? 1;
  final base = n > 1 ? 'every $n ${unit}s' : 'every $unit';
  return r['after_completion'] == true ? '$base after completion' : base;
}

PushConfiguration pushConfigurationFromJson(Map<String, dynamic> json) =>
    PushConfiguration(
      appId: json['app_id'] as String? ?? '',
      apiKey: json['api_key'] as String? ?? '',
      projectId: json['project_id'] as String? ?? '',
      senderId: json['sender_id'] as String? ?? '',
    );

Capture captureFromJson(Map<String, dynamic> j) => Capture(
  id: j['id'] as String,
  // An unknown status reads like a review that is ready.
  status:
      fromWire(CaptureStatus.values, j['status'] as String?) ??
      CaptureStatus.readyForReview,
  revision: _integer(j['revision']),
  kind: fromWire(SourceKind.values, j['kind'] as String?) ?? SourceKind.email,
  sender: _text(j['sender']),
  subject: _text(j['subject']),
  error: _text(j['error']),
  unverified: _integer(j['unverified']),
  deleted: j['deleted'] == true,
  coverageAcknowledged: j['coverage_acknowledged'] == true,
  questions: _questions(j['questions']),
  coverage: [
    for (final part in _objects(j['coverage']))
      if (part['status'] != 'parsed' && part['status'] != 'not-actionable')
        '${part['name'] ?? part['part']}: ${part['detail'] ?? part['status']}',
  ],
  attachments: [
    for (final attachment in _objects(j['attachments']))
      CaptureAttachment(
        id: attachment['id'] as String,
        name: attachment['name'] as String,
        mediaType: attachment['media_type'] as String,
        size: (attachment['size'] as num).toInt(),
      ),
  ],
  candidates: [
    for (final candidate in _objects(j['candidates']))
      // A state this client does not know must not require a valid proposal.
      if (fromWire(CandidateState.values, candidate['state'] as String?)
          case final state?)
        _candidate(candidate, state),
  ],
);

List<CaptureQuestion> _questions(Object? value) => [
  for (final question in value as List<Object?>? ?? const [])
    if (question is String)
      CaptureQuestion(text: question)
    else
      _question(question as Map<String, dynamic>),
];

CaptureQuestion _question(Map<String, dynamic> question) => CaptureQuestion(
  id: _text(question['id']),
  text: _text(question['text']),
  options: [
    for (final option in question['options'] as List<Object?>? ?? const [])
      option as String,
  ],
);

CaptureCandidate _candidate(
  Map<String, dynamic> candidate,
  CandidateState state,
) {
  final proposal = candidate['proposal'] as Map<String, dynamic>;
  final id = candidate['id'] as String;
  return CaptureCandidate(
    id: id,
    state: state,
    title: _text(proposal['title']),
    details: itemFromJson({...proposal, 'id': 'proposal:$id'}),
    changeId: _text(candidate['change_id']),
    question: _text(candidate['question']),
    options: [
      for (final option in candidate['options'] as List<Object?>? ?? const [])
        option as String,
    ],
    startAt: _text(proposal['start_at']),
    startDate: _text(proposal['start_date']),
    dueAt: _text(proposal['due_at']),
    dueDate: _text(proposal['due_date']),
    location: _text(proposal['location']),
    evidence: [
      for (final evidence in _objects(candidate['evidence']))
        '${evidence['part']}: ${evidence['excerpt']}',
    ],
  );
}

Board boardFromJson(Map<String, dynamic> j) {
  List<Item> column(String key) => [
    for (final i in j[key] as List? ?? [])
      itemFromJson(i as Map<String, dynamic>),
  ];
  return Board(
    open: column('open'),
    inProgress: column('in_progress'),
    done: column('done'),
  );
}
