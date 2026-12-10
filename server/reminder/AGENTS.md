# Purpose

Reminder scheduling, actions and delivery orchestration.

# Ownership

Due schedule processing, late/nag entries, Done, acknowledgement, snoozes, device validation and worker retries.

# Local Contracts

Persist schedule, occurrence, chat and audit changes in one transaction.
Actions are idempotent: repeated actions return the recorded result. Reject stale generations.
After each firing the schedule advances to the item's next offset or event start (`NextReminder`); nag applies only after the last.
An event keeps its later notifications: while `NextEventNotice` has a time, Done and Open close only the current firing and keep the schedule active at that time, and a snooze fires no later than it. Done after the start completes the event. Tasks and reminders end their chain on Open as before. Use domain completion and snooze rules. Check deliveries remain current before sending.
Reminder push data holds `reminder_id`, `title`, `scheduled_at`, `late`, `body` (`domain.ReminderNotice` at send time) and `address` (empty unless the item has a street address).
Use a sender interface; FCM belongs in `push`. Worker cancellation completes before storage closes.

# Work Guidance

Write failing behaviour tests before fixes. Preserve current wire and database contracts.

# Verification

From the root: `toolchain/run go go test -race ./reminder`.
Run `toolchain/architecture-check` for package boundaries.

# Child DOX Index

None.
