# Calendar week and day views

Status: implemented on 2026-11-30. Requested by the owner on 2026-11-29 with full autonomy ("spec it out, make designs, verify against the brand guide and the app, review, implement, deploy, send the APK"). The owner asked for a day view "similar to Google Calendar, where I can see all minute by minute vertically". Inline execution, no sub-agents. Review findings are applied in the text; the review record is at the end.

## Intent

The calendar shows one month and the agenda of one day. A month grid shows which days are busy, but not when in the day things happen, how long they last or where the free time is. The owner wants a week and a day view, and wants to swipe between periods instead of tapping arrows.

## Goals

- A Day / Week / Month switch on the calendar page.
- Day: one column, 00:00 to 24:00 on a vertical time axis, 1 px per minute. Items are blocks from their start to their end. Overlapping items sit side by side.
- Week: seven such columns, Monday to Sunday, with the same time axis.
- Items without a time (date-only items and items of 24 hours or more) sit in an all-day area above the time axis.
- Swipe left for the next period and right for the previous one, in all three views. The arrows stay.
- Tap an item in the day view to see the same card the agenda shows: details, colour and Delete.

## Non-goals and anti-goals

- No item creation, drag to move, drag to resize or tap-to-create on the time grid. Chat creates and changes items (calendar spec, "Not in this page").
- No server or schema change. `GET /v1/items` already returns items that overlap a range of at most 62 days.
- No repeat expansion. A repeating item shows its current occurrence only, as in the month view.
- A swipe that also fires while the owner scrolls vertically has failed.
- A view that hides the Day / Week / Month switch when it first opens has failed.
- A block whose top does not match its start time has failed.

## Approaches

1. **Time grid for Day and Week, swipe on release** (chosen). Day and Week share one time-grid widget. A horizontal drag that passes a distance or speed threshold moves one period, and the new period slides in. The vertical scroll view stays one widget, so the time position is kept across swipes.
2. Finger-following pages (`PageView`) for every view. Rejected: each page needs its own vertical scroll view, so the time position must be synced between pages, and the month page (which scrolls as one column with its agenda) would need a bounded height. More state for a small gain.
3. Week as a list of seven day agendas. Rejected: the owner asked for a Google-like time axis; a list shows no free time, and Day and Week would look unrelated.

## Design

### Page layout

All three views share the top of the page:

1. Screen header CALENDAR (unchanged).
2. 16 px gap, then the **view row**: a segment control Day | Week | Month on the left and the Today button on the right, 16 px apart. The segment follows the brand guide: 44 px high, Edge outlines, Panel fill, 14 px bold Muted labels; the selected segment has a Signal fill and White text (the "selected segment" Signal use). Today is the existing outlined button.
3. 16 px gap, then the **period bar**: a 24 px heading, a 14 px Muted second line, and the two grouped 44 px arrows on the right (unchanged shape).
   - Month: `November` / `2026`. Arrows: Previous month, Next month.
   - Week: `23–29 Nov` / `2026`; across months `30 Nov – 6 Dec`; across years `29 Dec – 4 Jan` / `2026–2027`. Arrows: Previous week, Next week.
   - Day: `Sunday` / `29 Nov 2026`. Arrows: Previous day, Next day.

Today moves from the agenda header to the view row, so it sits in one place for all three views and stays outside the arrow group. The month agenda header keeps its date only.

Month keeps its current behaviour: the whole page scrolls as one column (grid, then agenda). Week and Day keep the header, view row, period bar, (Week) the day-header row and the all-day area fixed; only the time grid scrolls. Otherwise the switch and the all-day items would scroll out of view when the grid opens at the morning hours. The all-day area shows at most three lanes in Week (about 71 px) and two bars in Day (96 px); with more it scrolls inside itself.

### Time grid (Day and Week)

- 60 px per hour, so 1 px per minute; the day is 1,440 px high. A 36 px hour column on the left shows `00:00` to `23:00` in 12 px Muted text, centred on each hour line; enlarged text widens the column so each label stays on one line. Hour lines use Line, 1 px. Week columns are separated by 1 px Line rules.
- 8 px of space above `00:00` keeps the first label whole; 44 px below `24:00` leaves room under the last hour line.
- A timed item is a block from its start to its end (`start_at` to `end_at`). A duration without an end ends the block at the start plus the duration, so it draws like an item with an end. An item with a start and no end or duration, or with only a deadline, gets a block from that time, labelled with its time (`Due 17:00` for a deadline). A block is as tall as its time and at least one line of text (25 px, 25 minutes); its top always matches the start. Text shows in whole lines only: as many as the block holds.
- A timed item that crosses midnight shows one block per day, clipped at 00:00 and 24:00. A timed item of 24 hours or more goes to the all-day area instead.
- Overlap: blocks are grouped into clusters of items whose drawn extents overlap (start to start plus the drawn height). Each cluster is split into columns; an item takes the first column that is free at its start. Each block in a cluster is the column width divided by the number of columns in that cluster.
- A block uses the month-bar style: the item colour at 28 % over Panel, a 2 px item-colour left edge, square corners, 4 px inner padding. Text is 12 px: the title in semibold Text, then (Day only, when it fits) the time range `09:00–09:30` and the location in Muted. A finished item has Muted text, as in the month bars.
- Now: in today's column, a 1 px Text line across the column with an 8 × 8 px Text square on the left edge, at the current minute. It moves each minute while the page shows. It is neutral: Signal red has no "now" use.
- Opening position: when Week or Day opens (from another view, from the bottom bar, or with Today), the grid scrolls so that one hour before now is at the top if the period contains today, else 30 minutes before the earliest timed item in the period, else 08:00. Arrows and swipes keep the current scroll position, so the same hours stay in view. Back from a day opened in the week returns the week to where it was scrolled.

### Day view

- All-day area: each all-day item is a 44 px high full-width bar in the block style with its title in 14 px; bars stack with 8 px gaps, at most two in view. With no items at all the area shows `Nothing planned.` in Muted text above the empty grid.
- Each block is a button. Tapping a block or an all-day bar opens the **item sheet**. Semantics label: `09:00–09:30, Dentist` (all-day: `All day, Trip`).
- With many overlapping items a block can be narrower than 44 px. This needs more than seven items at the same time, so the view accepts it. A block shorter than 44 minutes is also a target under 44 px high: the owner chose true lengths over 44 px blocks.

### Week view

- A day-header row above the grid: seven 44 px wide (at least) targets with the weekday (12 px Muted capitals) over the date (16 px). Today is underlined and bold, the selected day has the inset Signal frame, as in the month grid.
- All-day area: the month-bar lanes (bars of 12 px text: about 21 px, 4 px apart, continuation edges when an item continues past Monday or Sunday) for the week's all-day items, at most three lanes in view. The lane code is shared with the month grid.
- Blocks show the title only, wrapped over as many whole lines as the block holds, with no ellipsis. Back-to-back items stack in one column. Tapping a day header or anywhere in a day's column selects that day and zooms into the Day view; Back from that day zooms back out to the week. Blocks do not take taps of their own, because at about 46 px per column a cluster of two would give targets below 44 px. Each day column is one button with the semantics label `Monday 23 Nov, 2 items, Dentist, Workshop`.
- Width: seven 44 px columns plus the 36 px hour column need 344 px. The side gutters shrink first, as in the month view (24 px from 360 px wide). Below 344 px the columns shrink under 44 px; Android phones are at least 360 dp wide, so this only affects very narrow browser windows.

### Item sheet

A bottom sheet with the same card the month agenda shows (`CalendarItemCard`): time line, title, Delete, tags, Email and attachments, Details with the colour editor. In the sheet the card opens expanded. The sheet reads the item from the controller by ID on each change, so a colour change shows at once; when the item is gone (deleted) the sheet closes.

### Navigation and selection

- The controller keeps `view` (day, week, month) and `selected`. Switching views keeps `selected`: Week shows the week that contains it, Day shows it, Month shows its month.
- Day: previous/next move `selected` one day. Week: seven days. Month: one month and select its first day (unchanged).
- Today selects today in the current view.
- Opening the Calendar tab keeps the last view and selects today, as it does now.
- Load range: Month the six-week grid (unchanged), Week Monday to the next Monday, Day the selected day to the next day. Superseded loads are ignored (unchanged rule).

### Swipe

- The period content (the month grid with its weekday labels, or the week/day grid with its headers and all-day area) is a pager. A horizontal drag, by finger or mouse, moves the page under the pointer with the neighbouring period beside it; a release past half a page or a flick settles there, anything else springs back. Left goes forward, right goes back. The month agenda below the grid does not take swipes, so a card stays easy to scroll and tap.
- The controller loads the previous, current and next periods, so a neighbouring page shows its items while it is dragged in. Every week or day page opens at the same hours.
- Arrows and Today slide the pager over 300 ms (ease out). With reduced motion (`MediaQuery.disableAnimations`), or for a jump of more than one period, the page changes at once. The month pager takes the height of its pages and blends between two heights during a drag.
- Week and Day change by zooming over 200 ms, centred on the selected day's column: the day grows in from 85 % and the week grows away to 115 % while both fade; going back reverses it. Only period steps slide.
- Vertical scrolling wins when the finger first moves vertically; the drag recognisers compete in the gesture arena by axis.

## Brand and app checks

- Colours: Void, Panel, Line, Edge, Text, Muted, Dim, Signal (selected segment, selected-day frame) and the six label colours. No new colours.
- Signal uses: selected segment (selected state), selected-day frame (selected state), the bottom bar (active tab). The now line is neutral.
- Text sizes: 12 px minimum. Targets: segments, Today, arrows, day headers, week columns, day blocks and day all-day bars are at least 44 × 44 px (exceptions above: more than seven overlapping items, windows under 344 px).
- Square corners everywhere; no new cut corners.
- Spacing: 16 px header to view row, 16 px view row to period bar, 24 px period bar to weekday labels (month, unchanged) or to the day-header row (week), 16 px period bar to the all-day area (day), 8 px between all-day bars.

## Documents to change

- `docs/calendar-spec.md`: behaviour, data and "Not in this page" (week and day views leave that list).
- `docs/screens.md`, `docs/foundation.md`: Calendar layout and the view row.
- `brand/index.html`: Calendar layout rules and the example (Today moves to the view row), plus the stale two-item bottom-bar text in the same section.
- `docs/mockups/calendar.html`, `common.css`, PNG: Month, Week and Day phones.
- `app/lib/ui/AGENTS.md`, `app/lib/application/AGENTS.md`, `app/test/AGENTS.md`, `HANDOFF.md`.

## Left to the builder

- Widget split and names, as long as each file has one job.
- The exact clamp of the opening position near 24:00.

## Review record

Design review on 2026-11-29 (inline, against the brand guide, the foundation, the calendar spec and the current Flutter calendar):

1. Week blocks as their own buttons would be under 44 px wide in any overlap. Fixed: week columns are the buttons and open Day.
2. Short items would be a few pixels high and impossible to tap. Fixed: 44 px minimum, and overlap uses the drawn extent so a 15-minute item never hides the next one.
3. Scrolling the whole page in Week/Day would hide the switch when the grid opens at 08:00. Fixed: fixed top area for Week and Day.
4. An all-day area that scrolls with the grid disappears when the grid opens at 08:00, and a fixed one without a limit can fill the screen. Fixed: it stays fixed, capped at three week lanes or two day bars, and scrolls inside itself beyond that.
5. Swipes on the month agenda would change the month while the owner reads a card. Fixed: month swipes only on the grid.
6. Today beside the agenda date has no place in Week and Day. Fixed: Today moves to the view row in all views, and the brand guide changes with it.
7. A red now line would add a sixth Signal use. Fixed: Text colour.
