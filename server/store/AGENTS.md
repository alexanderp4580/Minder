# Purpose

SQLite persistence adapter.

# Ownership

Database opening, SQL migrations, transactions, JSON rows, event cursors, schedule projections and delivery state.

# Local Contracts

Only this package imports SQLite or executes SQL. Implement application contracts without application imports.
Keep derived reminder schedules in the same transaction as item/profile writes. Domain owns projection rules.
Return domain not-found errors for missing rows. Keep storage failures distinct from conflicts. Check row iteration before accepting collected values; a partial read must abort the transaction.
No snooze choices, reminder messages, action orchestration or provider calls belong here.

`ScheduleEventStarts(now)` runs once at server start, before the reminder worker. For each open or in-progress event with a pending `NextEventNotice` it creates a missing schedule, reactivates an ended one or brings a later active one forward. It is idempotent and logs counts only.

ItemsBetween selects overlapping event/date ranges, including stays that start before the query window.

Capture rows persist jobs, leases, revisions and provenance. Ingestion receipts and source links are unique; ClaimCapture serializes lease acquisition.

Capture review push outbox rows are unique per source revision/device. Source deletion redacts history and retains minimal replay tombstones; file cleanup resumes after restart.

Item reads derive source IDs from live provenance links; deleted sources never appear as downloadable item attachments.

`Deliveries` loads each due push with the current item body (an empty item when it is gone), so the push text reflects the item at send time.
`PurgeItem(id, keepPending)` deletes an item with its reminder schedule, occurrences and push deliveries, earlier pending changes, audit rows, chat entries, events and source links in one transaction. It returns the removed entry IDs and the sources left without an item. It logs counts, never titles.

`agent_turn` rows are the durable agent queue. `EnqueueAgentTurn` stores an optional owner entry and a queued turn in one transaction; a repeated turn ID returns the stored turn. `ClaimAgentTurn` takes the oldest queued turn only while no other turn holds an unexpired lease, in one serialized transaction; an expired lease is claimed again. `ReleaseAgentTurn` requeues a claimed turn. `OwnerTurnPending` ignores source arrivals.

`source` rows hold `domain.SourceRef` records: one per forwarded email (created at ingestion; migration 006 backfills existing captures) and one per reviewed chat source. `FindSources(query)` matches label or sender of live sources and owner chat messages containing the query (LIKE wildcards literal), newest first. A blank query or more than 20 matches is an `Invalid` error, so no match is dropped silently. `OpenReviews` lists the newest ten live reviews waiting for the owner (status `needs-answer` or `ready-for-review`); `Entry` reads one chat entry by ID. `RedactCapture` also marks the source deleted, clears its label and sender and redacts a chat source's own entry.

`Board(now)` narrows the read in SQL with `json_extract` (live status, no date, no recurrence, not an event, done tasks within the window plus a day of slack) and skips the per-item source lookup, then groups with `domain.BoardColumns`, which applies the exact rules. A test compares the SQL read with filtering every item in Go. SQLite still scans the item table; an index on a generated column would need a schema 7 migration, which would stop an older server from opening the database, so it waits until the table is large; the filtering and sorting rules stay in the domain.

# Work Guidance

Write failing behaviour tests before fixes. Preserve current wire and database contracts.

# Verification

From the root: `toolchain/run go go test -race ./store`.
Run `toolchain/architecture-check` for package boundaries.

# Child DOX Index

- `migrations/AGENTS.md`: numbered schema upgrades
