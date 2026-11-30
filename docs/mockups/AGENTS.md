# docs/mockups

## Purpose

- HTML phone mockups (412×892 portrait) of the chat, board and calendar layouts, with rendered PNGs

## Ownership

- `chat.html` and `chat.png`: the chat design draft (spec in `../screens.md`); Flutter goldens record current rendering
- `email-capture.html` and `email-capture.png`: English source summary, expanded structured fields, attachments and targeted duration choices in existing chat; governed by the email capture spec.
- `place-lookup.html` and `place-lookup.png`: draft of the Serper place-lookup offer, result preview and no-match states; governed by `../superpowers/specs/2026-11-13-place-lookup-design.md`
- `calendar.html` and `calendar.png`: the month view with the Day / Week / Month view row and Today, named coloured bars in the grid and the agenda (Delete, neutral chevron disclosure). Generated with the week and day mockup from one data set. Only this file carries the canonical orbital export the checker reads.
- `calendar-week-day.html` and `calendar-week-day.png`: three phones, the week (day headers, all-day lanes, seven time columns, the now line), the day (all-day bar, minute-by-minute blocks side by side) and the item sheet over the day. Governed by `../superpowers/specs/2026-11-29-calendar-week-day-design.md`; `.cal-*` view styles live in `common.css` and mirror the Flutter calendar.
- `calendar-events-review.html` and `.png`: pending approval, named coloured spanning events, week-boundary continuation, a party with Event/Starts/Ends and a plain Home location. The corrected draft uses shared styles and embedded Carbon 11.92.0 icons, the six existing label colours, editable details/agenda colour pickers and scripted chat creation/edit previews with Confirm and Discard. Governed by the approval draft in `../screens.md`; event colour is an owner-requested draft exception to the neutral palette. The approved app/calendar stays unchanged until approval.
- `board.html` and `board.png`: the implemented Board for tasks without a date, two phones side by side (To pick up with the Add a task field, its Add button and cards; In progress after Start with the Undo bar). Governed by `../superpowers/specs/2026-11-16-kanban-board-design.md`. Its `.board-*` styles live in `common.css` and mirror the Flutter `BoardScreen` under 720 px. The Flutter board golden records current rendering.
- `today`, `today-states`, `lists`, `item`, `profiles`, `assistant`, `settings`: design drafts that do not define current app behaviour. Use `../screens.md` and the Flutter calendar golden for the implemented calendar
- `common.css`: shared tokens and components for every mockup, including calendar layout and fixed orbital surfaces mirrored in the brand guide

## Local Contracts

- The mockup follows `../screens.md` and `../foundation.md`; no feature appears in it that is not in the spec
- Mockups use the brand tokens, fonts and Carbon icons of `../../brand/index.html`: square corners, one cut corner on the primary button. Signal red appears only for the focus frame, overdue or urgent state, the primary action, the selected or active state and live recording. No text is below 12 px and every control has a 44 × 44 px hit area
- Data is illustrative. Each mockup shows one `.demo` tag in its status bar, or above the Chat/Calendar frame. That tag is the only place the word "illustrative" appears in a mockup. Counts agree on every screen. Unknown details show as "?"
- A file with two states shows two phones side by side (`lists`, `profiles`)
- `toolchain/export-orbits.py` owns inline orbital SVGs from brand/orbital-*.svg. Regenerate them after source artwork edits.
- Chat and Calendar share the screen-header styles and fading rule; neither shows a presence/status line or a header button. Chat, Board and Calendar end with the shared `.nav three` bar (Chat, Board, Calendar). `today`, `today-states` and `lists` keep their older four-item draft bar, and `calendar-events-review.html` keeps its own scripted bar until its approval.
- Chat and Calendar have distinct fixed orbital compositions with travelling highlights. Capture stills with reduced motion; Flutter owns app lifecycle pauses.
- Every PNG is re-rendered after its HTML or `common.css` changes

## Work Guidance

- Fonts and icons load from Google Fonts and jsDelivr; rendering needs a network connection
- Render with Playwright (Chromium, `--no-sandbox`), viewport 412×892, device scale factor 2, 2.5 s wait for fonts and icons. For several phones, widen the viewport to the width of `.page`
- Render command (script saved outside the project, for example `/tmp/render.js`; arguments: this folder, then screen names without extension):
  `PATH=/home/deck/.nvm/versions/node/v22.23.2/bin:$PATH node /tmp/render.js "$PWD" today board`
- The script loads the `playwright` module from `/home/deck/SketchBook/Projects/AstraMoode/AstraCamillaGui/node_modules/playwright` and launches the Chromium at `/home/deck/.cache/ms-playwright/chromium-1243/chrome-linux64/chrome`. It opens each HTML, waits 2.5 s, sets the viewport width to the width of `.page`, and writes the PNG next to the HTML

## Verification

- Open every PNG: no overflow, no clipped text, no rounded card corners, fonts and icons loaded, no "undefined"
- Check counts and names against `../screens.md`

## Child DOX Index

- None
