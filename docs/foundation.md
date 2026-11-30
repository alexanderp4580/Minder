# Minder foundation (draft)

Status 2026-11-12. This file defines the shared design rules for chat and calendar. The values come from `../brand/index.html` and `mockups/common.css`. Where the two differ, the brand guide wins. Items marked "?" are not decided.

Scope: the chat screen and the calendar page ([calendar-spec.md](calendar-spec.md)). Other screens are not designed.

## Principles

- Chat is the main workspace. Minder answers requests and posts reminders there. The calendar shows dates.
- Minder nags in the conversation. A reminder is a message that stays until you act on it.
- Every action has a visible button. Typing is optional.
- Every request that creates or changes data shows a preview with Confirm, Edit and Discard.
- Everything on screen is Void, Panel, Edge or text colour. Signal red marks one thing at a time.

## Colour

| token | value | use |
|---|---|---|
| Void | #0a0a0a | screen background |
| Panel | #161616 | message, field, secondary button |
| Line | #3a3a3a | hairlines and dividers |
| Edge | #6b6b6b | outlines only, never text |
| Text | #f2f2f2 | main text |
| Muted | #b5b5b5 | secondary text, done fill |
| Dim | #8f8f8f | text-safe dim, the slash in numerals |
| Signal | #e0121a | the five uses below |
| Alert | #ff4448 | Signal-coloured text on Void |
| White | #ffffff | text on Signal |

Signal has five uses: the focus frame, an overdue or urgent state, the primary action, a selected or active state, live recording. Nothing else is red.

Label colours: Blue #3B86F0, Teal #34D1BF, Green #9BE38A, Amber #E9A020, Lilac #C3B0FF, Slate #6F879F. A label colour always shows with the label text.

Contrast ratios: to check against the brand guide for every pair used on the chat screen.

## Type

| role | face | size | weight | tracking |
|---|---|---|---|---|
| Screen title | Michroma, upper case | 22 px | 400 | 0.2 em |
| Countdown | Michroma | 20 px | 400 | 0.06 em |
| Item title in a frame | Chakra Petch | 20 px | 600 | normal |
| Card title | Chakra Petch | 18 px | 600 | normal |
| Button, primary | Chakra Petch | 16 px | 700 | 0.04 em |
| Message text | Chakra Petch | 15 px | 500 | normal, line height 1.4 |
| Button, secondary | Chakra Petch | 14 px | 700 | 0.04 em |
| Meta, time | Chakra Petch | 12 to 13 px | 500 | 0.02 em |
| Section label | Chakra Petch, upper case | 12 px | 600 | 0.1 em |

Rules:
- The smallest text is 12 px.
- Upper case is for short labels only: sender, card type, urgency.
- Buttons and meta text use mixed case.
- The app bundles its fonts. HTML guides and mockups load them from Google Fonts.
Titles use Michroma. All other text uses Chakra Petch.

## Space and shape

- Phone canvas 412 × 892 px. Chat content has 20 px side gutters. Gap between buttons is 8 px.
- Chat and Calendar share the Calendar header treatment. Use a 44 px row with the title at the left and no buttons.
- Header padding: 24 px at the top and sides, 16 px below the row. Add a 1 px rule below it that fades from left to right, from 50 % Text colour to clear, like the background lines. Centre the header at a maximum width of 760 px.
- Below 360 px, header side padding is 16 px and the title is 20 px. Otherwise the title is 22 px.
- The header has no presence or connection-status line. Show loading and connection errors in the content area.
- Chat leaves 32 px from the header rule to its first sender line.
- Message group: 16 px above the sender line, 6 px between the sender line and the message. The sender line carries the time: "Minder · 07:30" on the left, "You · 07:31" on the right, on the side of its message.
- Your message: 44 px left margin inside the gutter, so the box starts 64 px from the screen edge. Padding 10 px above and below, 12 px at the sides.
- Buttons in the chat are 44 px high. Secondary buttons have a Panel fill and a 1 px Edge outline. The brand guide sizes of 54 and 48 px apply to notifications.
- Buttons that share a row have equal gaps of 8 px. The primary button is always last in its row, so its cut corner sits at the bottom right of the row. Confirm is 1.3 times as wide as Discard. Snooze, Open and Done share one row.
- The composer is 68 px high: 8 px above the field and 16 px below it, with no hairline. The bottom bar's top line separates it from the bar. The field is a 44 px box with a 1 px Edge border and 14 px side padding. It is exactly as tall as the 44 px Send button, with the text centred. Send is last.
- Hairlines (Line colour, 1 px) separate regions. Cards use an Edge outline.
- Corners are square. The primary button has one cut corner at the bottom right (12 px). The mic button has the same cut (10 px).
- Every control is at least 44 × 44 px.
- The focus frame is four Signal corner brackets, 14 px, 2 px stroke, with no full border.

## Calendar layout

The calendar follows the Layout section of the brand guide.

- Use 8 px inside control groups, 16 px between related rows, 24 px between sections and 32 px between major blocks.
- The calendar content column is at most 520 px wide. Side gutters are 24 px at widths of 360 px and above.
- At narrower widths, reduce gutters to preserve seven 44 px day targets. The whole page scrolls on short screens.
- Leave 16 px after the header rule before month navigation. Show the month at 24 px, with the year below at 14 px.
- Leave 16 px after the header rule before the view row: the Day / Week / Month segment control (44 px, Edge outlines on Panel, 14 px bold labels; the selected segment has a Signal fill and White text) and Today, 16 px apart. Leave 16 px before the period bar.
- Group the two 44 px period arrows with an 8 px gap. Today stays outside that group.
- Leave 24 px before weekday labels, then 12 px before the date grid.
- Day targets are 56 px high, with 8 px between weeks. The selected frame is 44 × 44 px at normal text size.
- Grow day rows and selection frames when enlarged text needs more height. Keep the date and markers visible.
- Leave 32 px between the grid and agenda, and 16 px between the agenda heading and cards.
- Agenda cards use 20 px padding, an 18 px title and a Line outline. Leave 16 px between cards.
- Week and day time grids use 60 px per hour, a 36 px hour column with 12 px Muted labels (wider for enlarged text) and Line hour rules. Blocks are as tall as their time and at least 25 px (one line), show whole lines of text only, use the item colour at 28 % over Panel with a 2 px colour edge and 12 px text. The now line is 1 px Text with an 8 px square; it is not Signal.
- Week: leave 24 px after the period bar before the day headers, 8 px before the all-day lanes and 8 px before the grid. Day: leave 16 px after the period bar before the 44 px all-day bars (8 px apart) and 8 px before the grid.

## Content controls and links

- Routine text actions use Text, square bounds and a 44 × 44 px minimum target. Use a 6% Text wash on hover and 10% on press. Disabled actions use Dim.
- Keyboard focus uses a 2 px Text outline, 3 px outside the target.
- Calendar Details / Hide details has a down/up chevron, a Line divider and a label aligned with the card text. Leave 16 px before the divider and 12 px before the label. A source-dialog action uses a right chevron.
- Expanded fields use a 12 px Muted label, 4 px before the 15 px value and 16 px between fields. Timezones have their own Muted line.
- Address blocks wrap the complete address, with white underlining, an external arrow aligned to the first line and “Opens Google Maps” below. Address and contact taps keep the card expanded.
- Phone, Email, Website and Booking reference have separate labelled rows, like Address. Phone, email and website values use underlined Text; remaining instructions stay in Notes. Inline phone, email and HTTPS links use underlined Text. Booking references remain plain text and retain leading zeros. Phone links open a dialer; email links open a compose window. A failed open shows “Could not open this link.”

## Orbital background

- `brand/orbital-calendar.svg` and `brand/orbital-chat.svg` own the artwork in a 462×868 reference plane.
- Fixed Bézier paths follow the visible reference curves. Calendar uses the reference composition; Chat uses a shifted, tighter variant.
- The SVGs define atmospheric lighting, local edge gradients and a soft edge glow. Keep these layers still.
- Move short highlights along the paths over about 69 seconds (one loop is 68.571 s), easing in and out. The geometry does not rotate or change shape.
- Fit the reference plane with its aspect ratio preserved, aligned at the top and centred horizontally. Clip excess artwork at the viewport edge.
- Cache path metrics on size changes. Isolate static artwork and foreground from highlight repaints.
- Reduced motion hides travelling highlights. Hidden routes and backgrounded apps stop animation.
- Cards stay opaque. Decoration ignores taps and screen readers, and does not use Signal red.
- Run `python3 toolchain/export-orbits.py` after editing SVG sources; it updates Flutter data and guide/mockup SVGs.

## Icons

Carbon icons, pinned version @carbon/icons 11.92.0, loaded from jsDelivr. 18 to 22 px. They follow the text colour. Navigation icons use accessible labels: Calendar and Chat. The Flutter app uses Material icons; HTML mockups use Carbon.

## Chat components

| component | what it is | colour rule |
|---|---|---|
| Header | shared title row with a left-to-right fading rule below | title uses Text; rule uses Text at 50 % |
| Event line | centred text between two hairlines, for example "07:15 · Reminder 2 sent · no reply" | Muted |
| Sender line | "Minder · 07:30" or "You · 07:31", above a message, on its side | Muted |
| Your message | Panel fill, Edge outline, right side, 64 px left margin | none |
| Minder message | plain text on Void, no outline | none |
| Nag frame | a Minder message in the focus frame: urgency label, item title, one helpful sentence, buttons Done, Later and Start small, a countdown | Signal brackets, Alert label, Done is primary |
| Countdown | time to the next reminder in Michroma, next to a row of 12 squares that fill as time passes | Muted fill |
| Preview card | Panel-less card on Void with an Edge outline: type of change, item title, old value struck through, new value, buttons Confirm, Edit, Discard | Confirm is primary |
| Composer, text | text field and mic button, 68 px high, no hairline | mic is Signal |
| Composer, voice | cancel button, "Recording" label with timer, waveform, send button | Signal outline and waveform |

Only one primary button is Signal on screen at a time (?). On the current mockup the nag frame and the preview card each show one.

## States

Each state needs a design before the build:
- Waiting for the server: "Working" with a status square.
- Error: the problem and a Retry button.
- Empty conversation: Minder greets and says what is open.
- Reminder fired while the app is closed: a notification with Done, Snooze and Open.
- Voice mode: recording, sending, transcript shown as your message.
- Long conversation: scroll, with the newest message at the bottom.

## Copy

- Follow about 80% of ASD-STE100: 20 words or fewer, active voice, one word for one meaning.
- A message says what happened or what Minder needs. It names the item.
- A nag message gives one small first step for a painful task.
- No filler, no praise, no emoji.

## Open decisions

- ? Escalating nag wording and loudness. Defaults are in requirements §16.
- ? Whether the nag frame keeps its Done as the primary button when a preview card is also open.
- Orbital motion follows the background rules above. Countdown and progress motion remain design drafts.

## Mockup

`mockups/chat.html` and `mockups/chat.png` show the chat screen with a nag and a preview card.
