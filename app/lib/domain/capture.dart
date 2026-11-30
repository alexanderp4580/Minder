import 'dart:typed_data';

import 'item.dart';
import 'wire_value.dart';

/// The life of a source review.
enum CaptureStatus implements WireValue {
  received('received'),
  processing('processing'),
  readyForReview('ready-for-review'),
  needsAnswer('needs-answer'),
  reviewed('reviewed'),
  failed('failed');

  const CaptureStatus(this.wire);
  @override
  final String wire;

  /// The review is over: it failed or the owner finished it.
  bool get closed => this == failed || this == reviewed;
}

/// The life of one proposed item in a review. Superseded candidates never reach the client.
enum CandidateState implements WireValue {
  queued('queued'),
  pending('pending'),
  needsAnswer('needs-answer'),
  confirmed('confirmed'),
  discarded('discarded');

  const CandidateState(this.wire);
  @override
  final String wire;

  /// Still waiting for the owner: a question or a preview.
  bool get open => this == pending || this == needsAnswer;
}

/// Where reviewed material came from.
enum SourceKind implements WireValue {
  email('email'),
  chat('chat');

  const SourceKind(this.wire);
  @override
  final String wire;
}

class Capture {
  const Capture({
    required this.id,
    required this.status,
    required this.revision,
    this.kind = SourceKind.email,
    this.sender = '',
    this.subject = '',
    this.error = '',
    this.unverified = 0,
    this.deleted = false,
    this.coverageAcknowledged = false,
    this.questions = const [],
    this.coverage = const [],
    this.attachments = const [],
    this.candidates = const [],
  });
  final String id, sender, error;

  // ignore: unused-code
  /// Retain the source subject even while the review uses a generic heading.
  final String subject;
  final CaptureStatus status;
  final SourceKind kind;
  final int revision;

  /// Appointments the assistant dropped because the email did not back them up.
  final int unverified;
  final bool deleted, coverageAcknowledged;
  final List<CaptureQuestion> questions;
  final List<String> coverage;
  final List<CaptureAttachment> attachments;
  final List<CaptureCandidate> candidates;

  /// A review of text the owner pasted into chat. Cards stored before the field existed
  /// have no kind and are forwarded emails.
  bool get pasted => kind == SourceKind.chat;
  bool get processing =>
      status == CaptureStatus.received || status == CaptureStatus.processing;
  bool get needsCoverageReview => coverage.isNotEmpty && !coverageAcknowledged;
}

/// Something the assistant needs to know, with optional quick replies.
class CaptureQuestion {
  const CaptureQuestion({
    this.id = '',
    required this.text,
    this.options = const [],
  });
  final String id, text;
  final List<String> options;
}

class CaptureAttachment {
  const CaptureAttachment({
    required this.id,
    required this.name,
    required this.mediaType,
    required this.size,
  });
  final String id, name, mediaType;

  // ignore: unused-code
  /// Retain the source attachment byte count in the wire projection.
  final int size;
}

class CaptureCandidate {
  const CaptureCandidate({
    required this.id,
    required this.state,
    required this.title,
    this.changeId = '',
    this.question = '',
    this.options = const [],
    this.startAt = '',
    this.startDate = '',
    this.dueAt = '',
    this.dueDate = '',
    this.location = '',
    this.evidence = const [],
    this.details,
  });
  final String id, title, question;

  // ignore: unused-code
  /// Retain the pending change reference supplied with a review candidate.
  final String changeId;
  final CandidateState state;
  final String startAt, startDate, dueAt, dueDate, location;
  final List<String> options, evidence;
  final Item? details;
}

class AttachmentDownload {
  const AttachmentDownload(this.name, this.mediaType, this.bytes);
  final String name, mediaType;
  final Uint8List bytes;
}
