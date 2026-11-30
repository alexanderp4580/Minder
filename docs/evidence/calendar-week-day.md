# Calendar week and day views: evidence

Design: [calendar week and day design](../superpowers/specs/2026-11-29-calendar-week-day-design.md). Plan: [plan](../superpowers/plans/2026-11-29-calendar-week-day.md). Branch `calendar-views`, built on `ad0ceef`, which was merged to `main` first at the owner's request on 2026-11-29.

## Design checks

- Mockups `docs/mockups/calendar.html` and `calendar-week-day.html` were generated from one data set and rendered with Playwright at 412 px and scale 2. The first render had three defects, all fixed before the code: a phone frame with raw HTML in its `aria-label` that pushed the header down 21 px; a `.cal-time` grid class that clashed with the agenda's `.cal-time` label (the card grew to 1,456 px); and week titles broken mid-word ("Stan dup"), now one line with an ellipsis.
- Design review changes, recorded in the spec: week columns are the buttons (blocks would be under 44 px wide), blocks are at least 44 px high, the header and all-day area stay fixed over a scrolling grid, all-day areas are capped, the month agenda takes no swipes, Today moves to the view row, the now line is Text, not Signal.
- Brand check: Signal only on the selected segment, the selected-day frame and the active tab; square corners; no text under 12 px; 44 px targets except more than seven overlapping items in a day and windows under 344 px wide.
- `brand/index.html` calendar example and rules were updated; the guide rendered at 1280 and 390 px without page overflow. The example's bottom bar, which sat outside its frame and listed two items before this change, now sits inside with Chat, Board and Calendar.

## Local checks (2026-11-30)

| Check | Result |
|---|---|
| New tests failed before the code (`calendar_layout_test.dart`, `calendar_views_test.dart`) | Compile failures for the missing functions, then 11 day-view, 7 week-view and 5 swipe failures; then passed |
| Goldens `calendar.png`, `calendar-day.png`, `calendar-week.png` | Opened and compared with the mockups. The first month golden showed the segment fill missing (`Ink` painted under the orbital artwork); segments now have their own `Material`. The first day golden had a full-width divider; it now sits inside the gutters |
| `toolchain/run flutter flutter test` | 290 passed |
| `toolchain/run go go test -race ./...` | 18 packages ok |
| Calendar browser scenario against release web built from `ad0ceef` | Failed waiting for the Week button (expected) |
| `toolchain/calendar-local-check` on this branch's release web | PASS: week opens its day, the day block opens its card, Next day and a right mouse swipe move between days |
| `local-check`, `reminder-local-check`, `board-local-check`, `place-lookup-local-check`, `email-local-check` | PASS. The email scenario first failed: the fixture dates one appointment 5 days from today (4 December) while the scenario read a fixed November window; it now merges a fixed and a relative window |

Screenshots from the browser scenario: [month](local-calendar.png), [week](local-calendar-week.png), [day](local-calendar-day.png).

## Clean-up in the same branch

The owner asked to replace string comparisons such as `'in_progress'` with enums and to scan for other slop. Every closed value set is now a typed enum on both sides with the wire spelling unchanged (Go named string constants, Dart enhanced enums with `WireValue`); SQL binds the constants. The client's `dismissed` capture status was dead (the server never sends it) and is gone. Three month/day name tables became `date_names.dart`, hand-written ISO dates became `isoDate`, and `setAttributes` lost its repeated clear-then-set pairs.

## Release checks (2026-11-30)

| Check | Result |
|---|---|
| `toolchain/check` on `da986cc` | Exit 0; 290 Flutter tests passed |
| Release web build and `local-check`, `reminder-local-check`, `calendar-local-check`, `board-local-check`, `place-lookup-local-check`, `email-local-check` | All exit 0; week and day screenshots inspected |
| Coolify deployment `quf9pkwyswk88wvmusx59wj0` of `da986cc` | Finished, running:healthy, schema 6, no migration |
| APK 0.15.0 (code 2043) | Built, signer matches 0.13.3, sent to Telegram |

## Owner fixes (0.15.1, 2026-11-30)

| Fault | Reproduced by (red first) | Fix |
|---|---|---|
| Month swipe drops the shorter month, then it jumps | `a shorter month slides in level with the taller one`: entering top 276.2 px, old top 239 px | Switching periods align at the top |
| Blocks taller than their time; back-to-back items side by side | `a block is as tall as its time`, `back-to-back items stack in one column` | Blocks draw their length, at least one 25 px line; columns follow real ends |
| A duration drew and read unlike an end time | `a duration ends the block like an end time`, `a time range reads a duration like an end time`, `an agenda card reads a duration like an end time` | `Item.timedEnd` and `Item.lengthMinutes` feed the grid, the card and the details |
| `10:00` wrapped in the week | Probe at 1.3x text: the label needs 40.1 px in a 36 px column and takes two lines; `enlarged text keeps hour labels on one line` | `hourColumnWidth` measures the labels |
| Ellipsis cut titles | `no view cuts a title with an ellipsis` (4 found), `a card shows its whole title`, `blocks wrap their title` | Titles wrap or clip; block text shows whole lines only (`a short block shows whole lines only`) |
| Back from a day opened in the week left the calendar | `Back from a day opened in the week returns to the week`, `opening the page again forgets the way back to the week` | `returnsToWeek` and a `PopScope` |
| Back reset the week's scroll position (0.15.2) | `Back to the week keeps the week where it was scrolled`: 820 px became 540 px; `a day opened from a scrolled week opens at its own hours` failed on the lazy `_view` (820 px for 480 px) | The screen keeps the week's offset for Back and reads the view in `initState` |
| The swipe moved nothing until release, then played a canned slide (0.15.2) | `a drag moves the month under the finger beside the next`, `the next week shows its items while the drag is under way`, `every week page opens at the same hours`, `while dragging, the month height blends between both months`, `a mouse drag pages as a finger does` (each failed first) | `PeriodPager` on `PageView`; three-period loads |
| "Nothing planned." popped in while sliding (0.15.3) | `a loaded empty day keeps its text while the next loads` (text gone during the reload) | Empty text follows `CalendarController.covers`, not `loading` |
| Week to day slid sideways | `a day opened from the week zooms in, Back zooms out` | `ViewZoom` |

Goldens `calendar.png`, `calendar-details.png`, `calendar-day.png` and `calendar-week.png` were regenerated and opened: true block heights, `09:00–09:30` on the card, Ends and Duration rows for a duration item, clipped bar titles. Mockups were regenerated from `/tmp/mock/gen.py` (outside the repository) and re-rendered.

`toolchain/check` exited 0 (304 Flutter tests). Release web built; `local-check`, `reminder-local-check`, `calendar-local-check`, `board-local-check`, `place-lookup-local-check` and `email-local-check` exited 0.
Coolify deployment `tuzsvxomhc48dzrum977pqeg` of `501667a`: finished, running:healthy, schema 6, no migration. APK 0.15.1 (code 2044) sent to Telegram.
0.15.2: `toolchain/check` exited 0 (313 Flutter tests); release web and the six browser scenarios exited 0; mid-drag screenshots on release web (mouse) showed November moving with December beside it and two week pages at the same hours. Coolify deployment `yle5qu3idgtge0bzllyyymjx` of `22f928f`: finished, running:healthy, schema 6, no migration. APK 0.15.2 (code 2045) sent to Telegram.

## Not verified

- No Android emulator; phone rendering and swipe feel need the owner's phone.
