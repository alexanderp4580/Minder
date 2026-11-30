# Purpose

Pure Dart values and interfaces.

# Ownership

Entry/item values, repository failures, chat/item/push repositories and native device contracts.

# Local Contracts

Import only domain files and Dart SDK libraries. No Flutter, HTTP, JSON factories or platform channels.
Use typed values for server and notification data.

Capture/source values and repository methods are typed; dates without times stay date-only and event overlap excludes checkout.


`Item` retains kind, notes, reminder offsets and the optional explicit remindAt. `Item.timedEnd` is the end time, else the start plus the duration; the calendar uses it everywhere. `links.dart` finds visible phone, email and web spans and encodes Google Maps searches. `LinkLauncher` opens HTTPS, tel and mailto targets through a data adapter. Booking references and dates stay plain text, including numeric references with leading zeros in labelled booking/reference context. Phone matching accepts labelled numbers directly after a colon and non-breaking spaces. International “(0)” trunk markers drop from dial targets; visible source text stays unchanged.


`Item` carries phone, email, website and bookingReference as typed values, plus `details` as an ordered `Detail` label/value list. `BookingDetails` separates clearly labelled older contact/reference lines for display, keeps conflicts and calendar UID/sequence Ref lines in Notes, and never writes to the server.

`Capture.kind` is `chat` for a review of pasted text (`pasted`); a card without it is a forwarded email. `maxMessageBytes` is the server's 400,000-byte message limit. `Capture.unverified` counts appointments dropped in older reviews; candidate state `queued` means not yet published. `CaptureCandidate.details` is a read-only Item projection of a proposal for shared detail rendering. Its synthetic ID never authorizes item changes. `capture_questions.dart` supplies duration choices for older captures and English duration labels.

`Entry.options` holds quick replies the server computed; only a place-lookup offer has them (`Skip`, `Look it up`).

Closed value sets are enhanced enums that implement `WireValue` (`wire_value.dart`): `ItemStatus`, `ItemKind`, `ItemColor`, `LocationKind`, `DateEnd` (item.dart), `EntryKind`, `ChangeState`, `ChangeAction` (entry.dart), `CaptureStatus`, `CandidateState`, `SourceKind` (capture.dart). Each member carries the server's spelling; `fromWire` returns null for an unknown one. `ReminderState` is the client's reading of a firing (active, superseded, cancelled, handled). `calendar_period.dart` owns `CalendarView`, `periodRange`, `periodDays`, `periodOffset`, `stepSelected`, `weekStart` and `monthGridStart`; `calendar_layout.dart` owns `isAllDay`, `layoutDay` (blocks as tall as their time and at least `minBlockMinutes` 25, overlap columns), `assignLanes` and `openingMinute`.

`Board` groups tasks into `open`, `inProgress` and `done` lists in the server's order; `boardStatuses` lists the three board statuses and `ItemStatus.column` names their columns (To pick up, In progress, Done). `ItemDeletion` (preview, Confirm, Keep) is shared by `ItemRepository` and `BoardRepository`; `BoardRepository` loads the board, adds, moves and edits a task; moves can restore a prior completion time. `RepositoryFailure.conflict` marks a 409.

`Capture.subject`, `CaptureAttachment.size` and `CaptureCandidate.changeId` retain source metadata in the wire projection even when the current UI does not read them. Their documented declaration-level unused-code exceptions preserve that contract.

# Work Guidance

Keep responsibilities focused. Preserve existing widget appearance during refactors.

# Verification

From root: `toolchain/run flutter flutter test`, `toolchain/run flutter flutter analyze`, `toolchain/architecture-check`.

# Child DOX Index

None.
