# Event start notifications plan

Design: [event start notifications](../specs/2026-12-02-event-start-notifications-design.md). Inline execution, test first.

1. Domain: tests for `NextReminder` with the event start (timed, date-only at 00:00 local, past start dropped, tasks unchanged) and `ProjectReminder` (start only, base before start, offsets plus start). Then `eventStart`, `NextEventNotice` and the projection change.
2. Reminder service: tests on real temporary SQLite. An event with offsets fires each offset and then the start. Done and Open on an earlier event reminder keep the start notification and do not complete the event. Snooze past the start is pulled to the start. Done on the start notification completes the event. A task still ends its chain on Open. Then change `Act`.
3. Store: test that `ScheduleEventStarts` creates a missing schedule, reactivates an acknowledged one, brings a later active one forward, and ignores done events, tasks and past starts. Then implement and call it from `cmd/minder` before the worker starts.
4. App: widget test for the event Reminders row, then `CalendarItemDetails`. Bump version to 0.17.0+49.
5. Docs: domain, reminder, store and UI AGENTS.md, notifications spec, requirements, HANDOFF.
6. Verify: `toolchain/check`, release web and the reminder and calendar browser scenarios. Merge, deploy through Coolify, read back health, build the arm64 APK, verify the signer and send it to Telegram.
