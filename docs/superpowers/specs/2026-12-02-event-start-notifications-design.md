# Event start notifications

Approved by the owner on 2026-12-02 in chat.

## Intent

Every event notifies the owner when it starts. Today an event notifies only when it has a reminder time, offsets or a profile, and none of these can fire at the start (the shortest offset is 10 minutes).

## Goals

- Each open or in-progress event fires a notification at its exact start: `start_at`, or 00:00 local on `start_date` for a date-only event.
- The start notification comes in addition to the event's other reminders and follows them in the existing chain.
- Acting on an earlier reminder of an event does not cancel the start notification. Done, Open and Snooze close only that reminder. Done on the start notification (or a later nag) completes the event as before.
- Existing open events with a future start get the start notification.

## Non-goals

- Tasks and reminders keep today's rules, including acknowledgement ending their chain.
- No new offset choice, setting or switch: the start notification is always on.
- Events whose start has passed do not fire a late start notification when they are saved.

## Approaches

1. **Implicit start time in the domain projection (chosen).** `NextReminder` adds the event start to the offset times. No stored data changes, no migration, and the existing chain, nag and catch-up logic apply.
2. Store a 0-minute offset on each event. Needs a new offset choice, a data backfill, and the agent or the owner could remove it, which breaks "all events".
3. A separate start-notification scheduler. Doubles the schedule, occurrence and delivery pipeline for one rule.

## Design

- `domain.eventStart(item)`: start time of an event, or false for other kinds and events without a start.
- `domain.NextReminder` returns the earliest of the offset times and the event start, strictly after the given time.
- `domain.ProjectReminder`: offsets keep their rule (they replace the item or profile reminder). Without offsets, an item or profile reminder that is still to come and comes before the next start notification fires first; otherwise the start notification is projected, with the item or profile nag.
- `domain.NextEventNotice(item, now)`: the next notification still due for an event; false for other kinds.
- `reminder.Service.Act`: when `NextEventNotice` returns a time, Done acknowledges instead of completing, Open keeps the schedule active at that time, and Snooze fires no later than that time.
- `store.ScheduleEventStarts(now)` runs once at server start. For each open or in-progress event with a pending notice it creates a missing schedule, reactivates an ended one, or brings an active one forward. It logs counts only.
- App: event details show `at start` in the Reminders row (`1 day, 1 hour before, at start`, or `At start` alone). Version 0.17.0.

## Builder calls

- Date-only events fire at 00:00 local, as the owner chose.
- The start notification uses the nag of the item (with offsets or `remind_at`) or of its profile; an event with neither fires once.
