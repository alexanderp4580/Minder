# Calendar page

Status 2026-11-30. The owner asked for a calendar page with month, week and day views. The page shows items and can delete them. Chat stays the place where you create and change items. Design rules: [foundation.md](foundation.md). Evidence: [evidence/m1.md](evidence/m1.md), [evidence/calendar-week-day.md](evidence/calendar-week-day.md). Week and day design: [design](superpowers/specs/2026-11-29-calendar-week-day-design.md).

## Behaviour

- Chat and Calendar use the same title row, padding and fading rule. The header has no buttons. A shared bottom bar opens the other screen (see [foundation.md](foundation.md)).
- A view row under the header holds a Day / Week / Month segment control and Today. The selected segment has a Signal fill and White text. Today selects today in the current view. Opening the page keeps the last view and selects today.
- The month view shows one month as a grid. Weeks start on Monday. The grid always shows six weeks, so days of the next and last month show dimmed.
- Day targets are 56 px high, with 8 px gaps between weeks and an inset 44 px selection frame. Named coloured bars under the dates show items; a bar continues across week boundaries with the same colour and a week row grows by one lane per overlapping bar. Today is underlined. The selected day has a red frame. Opening the page selects today.
- The period bar shows a 24 px heading and a 14 px second line: `November` / `2026`, `23–29 Nov` / `2026` (`30 Nov – 6 Dec` across months, `2026–2027` across years), `Thursday` / `26 Nov 2026`. Grouped arrows on the right move one month, week or day. Moving the month selects its first day; a week or day move keeps the weekday.
- Periods are pages in every view. A horizontal drag (finger or mouse) moves the page under the pointer with the next or previous period beside it, items included; a release past half a page or a flick settles on that period, anything else springs back. Left goes forward, right goes back. The arrows and Today slide the same pages over 300 ms (at once with reduced motion or for a jump of more than one period). In the month view the grid's height follows the drag between two months of different heights. Only the grid takes swipes, not the agenda.
- Switching views keeps the selected day: Week shows its week, Day shows it, Month shows its month.
- Under the grid, the agenda lists the items of the selected day, earliest first. Each entry shows the time (`09:00–09:30` when the item has an end or a duration), the title and small tags for duration, priority, location, list and repeat. A finished item is struck through. Each card has a Delete control (a 44 px square at the top right). It opens a dialog with the server preview of what the delete removes, with Delete and Keep it. Leaving the dialog any other way keeps the item and discards the preview. A repeating item says that all occurrences go. Delete removes the item and its data and cannot be undone from the calendar; Undo is on the chat result card.
- An item sits on its start day, else its deadline day. An item with neither does not show. An item with a start shows "09:00". An item with only a deadline shows "Due 17:00".
- An empty day says "Nothing planned." once its items are known; a reload or a swipe does not hide and re-show it.
- Without a connection, the page keeps its last items and shows the error with a Retry button.
- Agenda times show in the device time zone. Expanded start/end rows use source wall clocks and timezones when supplied.
- The authored Calendar orbital artwork sits behind the page. Motion and accessibility rules live in the foundation.
- The month view scrolls as one column. Calendar content is at most 520 px wide; the shared header is at most 760 px. Use 24 px content gutters at 360 px and above.
- Short screens and enlarged text can scroll the agenda into view. Day rows grow to keep dates and markers visible.

### Week and day

- Day and Week share a time grid: 60 px per hour (1 px per minute), a 36 px hour column with `00:00` to `23:00` (wider when enlarged text needs it, so each label stays on one line), Line hour rules, 8 px above 00:00 and 44 px below 24:00. Only the grid scrolls; the header, view row, period bar, week day headers and all-day area stay fixed.
- A timed item is a block from its start to its end, as tall as its time and at least one line of text (25 px), its top at the start. A duration without an end ends the block at the start plus the duration, so it draws like an item with an end. A start alone or a deadline alone gives a 25 px block labelled `09:15` or `Due 17:00`. Blocks show whole lines of text only and never an ellipsis. An item crossing midnight shows a block on each day. Date-only items and items of 24 hours or more sit in the all-day area. Overlapping blocks share the width of the day in columns; back-to-back items stack in one column.
- Blocks use the bar style: the item colour at 28 % over Panel and a 2 px colour edge. Finished items have Muted text.
- Today's column shows a 1 px Text line with an 8 px square at the current minute. It is neutral.
- The grid opens one hour before now when the period holds today, else 30 minutes before the first timed item, else at 08:00. It opens afresh on a view change, on Today and when the page opens; arrows and swipes keep the hours in view, and Back from a day returns the week to where it was scrolled.
- Day: up to two 44 px all-day bars in view (more scroll). Each block and bar is a button; a block shorter than 44 minutes is a shorter target, because blocks show their true length; it opens the item's agenda card, expanded, in a bottom sheet. The sheet follows the item: a colour change shows at once and Delete closes it. An empty day says "Nothing planned."
- Week: day headers (weekday over the date, today underlined, the selected day framed in Signal), up to three lanes of all-day bars, and seven columns. Blocks wrap their title over the lines they hold and take no taps: each day column and each header is one button that opens that day. The day zooms in from its column; Back zooms out to the week. A day chosen with the Day segment leaves the page on Back. Columns stay at least 44 px from 344 px wide; side gutters shrink first.
- Agenda cards have 20 px padding and an 18 px title. Shared spacing rules live in the brand guide and foundation.

- Disclosure rows use a neutral white label, down/up chevron and square interaction states. The 44 px target aligns with the card text under a Line divider. Source-dialog actions use a right chevron. The approved content-control rules live in `../brand/index.html` and the foundation.
- Tap a card or its 44 px Details button to expand it in place. Hide details collapses it. Available rows show Starts, Ends, Due, Duration, Type (Event for event), Colour, Location or Address, Checkout only for a stay, Phone, Email, Website, Booking reference, Notes and Reminders. Two different nonempty start/end timezones use Departs and Arrives. A timezone without a timestamp adds no row.
- Each item has one of six label colours (blue, teal, green, amber, lilac, slate); older items show Slate. Details edits the colour through a versioned preview that Apply confirms. Chat previews show the same picker and change only the pending proposal until Confirm.
- A location the agent classes as a street address (`location_kind` address) shows as Address and opens Google Maps. Any other location (for example Home) shows as plain Location with no link. An unclassified location is plain.
- Date-only ranges include their last date when `date_end` is inclusive. Only `checkout` ends exclusively and uses Checkout wording; an empty `date_end` keeps the older exclusive end.
- The address appears as a wrapping white underlined block with an external arrow and “Opens Google Maps”. It opens a Google Maps search. Phone, Email, Website and Booking reference have separate rows. Only remaining instructions appear in Notes. Labelled metadata in older notes is separated for display without a server write; conflicting values and calendar UID/sequence Ref lines stay in Notes. Notes use the same Markdown renderer as chat (same bullets, spacing and text style), capped at 600 characters, with underlined phone numbers, email addresses and HTTPS links. Dates and booking references stay plain text. Links open only after a tap, through the dialer, email app or browser; a failed launch shows a message. Only HTTPS, tel and mailto targets open.

## Data

- `GET /v1/items?from=<time>&to=<time>` returns the items that overlap `[from, to)`. The range must be at most 62 days. The month view asks for the six-week grid, the week view for Monday to Monday, the day view for one day.
- The page loads when it opens and when you change the view or the period. It reloads after a colour change. `POST /v1/items/{id}/color` previews a colour edit with the item version; `POST /v1/changes/{id}/color` changes a pending proposal.

## Item fields behind it

- `start_at`: when the item begins. `due_at`: the deadline. The start must not be after the deadline.
- `duration_minutes`: 1 to 10,080. `priority`: 1 (highest) to 5. Zero means not set.
- A profile reminder counts from the deadline, else from the start.
- A repeating item needs a start or a deadline. Completing it moves the start, the deadline and the reminder by the same distance. Across a daylight-saving change, the start of an item that also has a deadline can move one hour against the local clock.
- The assistant sets `start_at` for appointments and meetings, and `due_at` only for deadlines.

## Not in this page

- Creating or changing items, drag and drop, tap-to-create on the time grid, repeat expansion, search, phone calendar sync. The approved layouts are in `mockups/calendar.html` (month) and `mockups/calendar-week-day.html` (week, day and the item sheet), with their PNGs. The goldens `../app/test/goldens/calendar.png`, `calendar-week.png` and `calendar-day.png` show the current design.
