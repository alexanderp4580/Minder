import 'package:flutter_test/flutter_test.dart';
import 'package:minder/data/wire.dart';
import 'package:minder/domain/capture.dart';
import 'package:minder/domain/item.dart';

void main() {
  test('optional item fields keep wire defaults and date-only values', () {
    final item = itemFromJson({
      'id': 'i',
      'title': 'Task',
      'status': 'future-status',
      'start_date': '2026-12-01',
      'end_at': '',
      'details': null,
    });
    expect(item.status, ItemStatus.open);
    expect(item.startDate, DateTime(2026, 12));
    expect(item.endAt, isNull);
    expect(item.priority, 0);
    expect(item.notes, '');
    expect(item.details, isEmpty);
    expect(item.reminderOffsets, isEmpty);
  });

  test('nested capture values preserve old questions and known candidates', () {
    final capture = captureFromJson({
      'id': 'capture',
      'status': 'future-status',
      'questions': [
        'Old question',
        {
          'id': 'q',
          'text': 'New question',
          'options': ['Yes', 'No'],
        },
      ],
      'coverage': [
        {'status': 'parsed', 'name': 'Body'},
        {'status': 'failed', 'part': 'PDF', 'detail': 'Unreadable'},
      ],
      'attachments': [
        {
          'id': 'a',
          'name': 'form.pdf',
          'media_type': 'application/pdf',
          'size': 42,
        },
      ],
      'candidates': [
        {'state': 'future-state'},
        {
          'id': 'candidate',
          'state': 'pending',
          'proposal': {
            'title': 'Task',
            'status': 'open',
            'notes': 'Keep notes',
            'details': [
              {'label': 'Reference', 'value': '0012'},
            ],
          },
          'evidence': [
            {'part': 'Body', 'excerpt': 'Source sentence'},
          ],
        },
      ],
    });
    expect(capture.status, CaptureStatus.readyForReview);
    expect(capture.questions.first.text, 'Old question');
    expect(capture.questions.last.options, ['Yes', 'No']);
    expect(capture.coverage, ['PDF: Unreadable']);
    expect(capture.attachments.single.name, 'form.pdf');
    expect(capture.candidates, hasLength(1));
    final candidate = capture.candidates.single;
    expect(candidate.details!.id, 'proposal:candidate');
    expect(candidate.details!.notes, 'Keep notes');
    expect(candidate.details!.details.single.value, '0012');
    expect(candidate.evidence, ['Body: Source sentence']);
  });

  test('capture optional arrays remain empty when absent', () {
    final capture = captureFromJson({'id': 'c'});
    expect(capture.questions, isEmpty);
    expect(capture.coverage, isEmpty);
    expect(capture.attachments, isEmpty);
    expect(capture.candidates, isEmpty);
  });

  test(
    'malformed nested objects still fail instead of silently losing data',
    () {
      expect(
        () => itemFromJson({
          'id': 'i',
          'title': 'Task',
          'details': [42],
        }),
        throwsA(isA<Error>()),
      );
      expect(
        () => captureFromJson({
          'id': 'c',
          'attachments': [42],
        }),
        throwsA(isA<Error>()),
      );
    },
  );
}
