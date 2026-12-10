# Purpose

Pure Go values and business rules.

# Ownership

Items, built-in profile defaults, proposals, chat values, recurrence, reminder policy, identifiers and operation errors.

# Local Contracts

Use the standard library only. Keep HTTP, SQL, SDKs and adapter imports out.
`enums.go` types every closed value set as a named string with constants: `ItemStatus`, `ItemKind`, `ItemColor`, `LocationKind`, `DateEnd`, `EntryKind`, `ChangeAction`, `ChangeState`, `CaptureStatus`, `CandidateState`, `CoverageStatus`, `ReminderState`, `ReminderAction`, `Frequency` and `Actor`; `TurnKind`, `TurnState`, `SourceKind`, `LookupKind`, `FailureReason` and the error `Code` live beside their values. Constants keep the wire spelling, so JSON and stored rows do not change. Compare against constants, never string literals; SQL binds them as arguments. A closed firing stores the `ReminderAction` that closed it (`ReminderAction.Closed`).
`Complete` advances recurrence; `SnoozeAt` uses the item zone. UTC storage times retain their item timezone.
`CaptureQuestion` (`id`, `text`, `options`) also decodes a bare string, the form older stored captures use. `ProjectReminder` derives a schedule projection; persistence writes it atomically with item/profile changes. An item may hold `reminder_offsets_minutes` (10, 30, 60, 120, 1440, 2880, 4320, 10080; `NormalizeOffsets` sorts longest first). `NextReminder` picks the earliest offset or event start after a time and drops past ones. Offsets of date-only items anchor at 09:00 local; an event starts at `start_at`, or 00:00 local on `start_date`. `NextEventNotice` returns the next notification still due for an event and nothing for other kinds. `ReminderNotice` words a firing relative to its send time: `Starts in 30 minutes`, `Starts in 1 week`, `Started 5 minutes ago`, `Due in 2 hours`, `Overdue by 1 day`; date-only items use today, tomorrow and whole days in the item zone. It anchors on the deadline, else the start, and adds the place, with `Address` only for a street address. Without offsets, `ProjectReminder` keeps an item or profile reminder that is still to come and fires before the next start notification; otherwise it projects the start, with that reminder's nag.

Items distinguish event end from deadline, and date-only ranges from instants. Event ranges are half-open; Overlaps uses the viewing timezone. Travel retains start/end zones. Date-only recurrence advances local dates without creating a timed reminder.

Capture values carry source metadata, attachment manifests, coverage, candidate revisions and follow-up answers without provider or storage code.

The lookup offer (`Offer{Kind, Query}`, kinds maps, places, search) is a minder entry with fixed text, for example `Search Google Maps for "<query>"?` (`OfferText`, `ParseOffer`; an unknown kind or blank query is refused); `IsLookupReply` accepts `Look it up`. `Entry` marshals a computed `options` (`Skip`, `Look it up`) for a well-formed offer only; nothing stores it.

`Change.RemovedEntryIDs` (`removed_entry_ids`) lists chat entries a delete removed. `Audit.ItemDeleted` marks the audit row that lets Undo restore a deleted item.


Items carry `details`, an ordered label/value list. Proposals replace it with `details` or empty it with `clear_details`. Validation trims pairs, drops blank labels or values and accepts at most 10 pairs, labels up to 60 characters and values up to 2,048. `DetailsText` renders literal `Label: value` lines for previews.

Items and proposals carry optional `phone`, `email`, `website` and `booking_reference` strings, with clear flags on proposals. Phone/email/reference accept at most 200 characters; website accepts 2048. References retain leading zeros. `NormalizeBookingDetails` promotes clearly labelled legacy note lines, preserves conflicts and instructions, and leaves calendar UID/sequence Ref lines alone.

`FailureReason` (`ReasonCutOff`, `ReasonEvidence`, `ReasonNoReview`, `ReasonUnreadable`, `ReasonUnparsed`, `ReasonTimeout`, `ReasonLimit`, `ReasonOther`, `ReasonReviewItemMissing`) gives each email failure one fixed sentence; `ReasonOf` classifies an error and `ModelError.Reason` carries it. Candidate state `queued` means proposed but not yet published; `Capture.Unverified` is kept for older records only. `AsksDuration` recognises duration questions. `ReviewPatch.Summary` and `.Notification` carry the model's opening and push text; `Capture.Notification` stores the latter.

`AgentTurn` (kinds `owner`, `source_arrival`, `review_reply`; states `queued`, `active`, `done`, `failed`) points at retained text by entry or source ID and lists the entries its commit wrote. `ArrivalTurn(source, revision)` has a fixed ID, so one source revision queues one turn. `AgentOutcome` is the agent's unsaved decision; `ReviewPatch` carries candidates to add or change in one source's review and leaves omitted candidates alone.

`SourceRef` (kinds `email`, `chat`) names retained material; `SourceDocument` pairs it with its `CaptureDocument`. `ErrSourceUnavailable` (deleted) and `ErrSourceUnreadable` (kept but unreadable) are the tool-facing read failures. `Capture.Prepared` marks a source whose files are stored and whose arrival turn is queued; `Capture.Kind` is `chat` for a review of pasted text. `ChatLabel` names a chat source from its first line.

`OnBoard` puts a task on the board when it is a task or reminder (not an event), has no `start_at`, `due_at`, `start_date` or `due_date`, has no recurrence and is open, in progress or done. A reminder time is not a date. Every live item is on the calendar (it has a date) or on the board (it has none). `BoardColumns(items, now)` groups and sorts it: open and in progress by priority (1 first, unset last), then oldest first; done by completion time, newest first, limited to `BoardDoneDays` (14) and `BoardDoneLimit` (30). Columns encode as lists, never null. `Proposal.Status` (`open` or `in_progress`) lets the agent start or reopen a task.

`Placement` returns typed `Place` values for Board, Calendar or neither. `TaskEdit` contains optional title, notes and priority fields; absent values preserve stored fields.

# Work Guidance

Write failing behaviour tests before fixes. Preserve current wire and database contracts.

# Verification

From the root: `toolchain/run go go test -race ./domain`.
Run `toolchain/architecture-check` for package boundaries.

# Child DOX Index

None.
