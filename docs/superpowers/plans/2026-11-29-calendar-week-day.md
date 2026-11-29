# Calendar Week and Day Views Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Day and Week time-grid views beside the month view, with a Day / Week / Month switch and swipes between periods.

**Architecture:** Pure layout rules (all-day test, day segments, overlap columns, lanes, opening minute, period maths) live in `app/lib/domain/calendar_layout.dart` and `calendar_period.dart`. `CalendarController` owns the view, the selected day and the load range. The UI splits into the view row, month view, a shared time grid (Day and Week), the item card and sheet, and a swipe wrapper. No server change.

**Tech Stack:** Flutter 3 (Dart), `flutter_test` widget and golden tests, Playwright browser scenario on release web.

**Spec:** `docs/superpowers/specs/2026-11-29-calendar-week-day-design.md`

## Global Constraints

- 60 px per hour (1 px per minute); hour column 36 px; 8 px above 00:00; 44 px below 24:00 so a late block keeps its full height (spec change, see Task 1).
- Blocks at least 44 px (44 minutes) high; the top always matches the start.
- A timed item of 24 hours or more, and every date-only item, is all-day.
- Week all-day area: at most three 20 px lanes (4 px apart) in view; Day all-day bars 44 px, 8 px apart, at most two in view; beyond that the area scrolls inside itself.
- Swipe: at least 64 px or 300 px/s, more horizontal than vertical; left = next. Slide 200 ms ease out; instant with `MediaQuery.disableAnimations`.
- Opening minute: today in period → now − 60; else earliest timed start in period − 30; else 480 (08:00); clamp 0..1440.
- Signal only for the selected segment, selected-day frame and the active tab. Now line is Text. No text under 12 px. Targets 44 × 44 px.
- Copy: segments `Day`, `Week`, `Month`; tooltips `Previous day/week/month`, `Next day/week/month`; titles per spec (`23–29 Nov` / `2026`, `30 Nov – 6 Dec`, `29 Dec – 4 Jan` / `2026–2027`, `Sunday` / `29 Nov 2026`); `Nothing planned.`; day-column semantics `Monday 23 Nov, 2 items, Dentist, Workshop`; block semantics `09:00–09:30, Dentist`, `All day, Trip`, `Due 17:00, Pay rent`.
- App version 0.15.0+43 (split arm64 APK code 2043).

## Review Focus

1. A timed item crossing midnight: one block on each day, clipped at 00:00 and 24:00 (Task 1 test `splits an item across midnight`).
2. A start-only or deadline-only item: a 44 px block, labelled `09:15` or `Due 17:00` (Task 1, Task 4 tests).
3. Changing view after moving months: `selected` stays and the new range loads; a slow load of the previous view cannot replace the new one (Task 2 test `a superseded week load is ignored`).
4. A vertical scroll on the grid must not switch period (Task 6 test `a vertical drag scrolls and keeps the period`).
5. Deleting an item from the sheet closes the sheet; a colour change shows in the open sheet (Task 4 tests).

---

### Task 1: Calendar layout rules (domain)

**Files:**
- Create: `app/lib/domain/calendar_period.dart`, `app/lib/domain/calendar_layout.dart`
- Modify: `app/lib/ui/calendar_week.dart` (use `assignLanes`), spec Global Constraints line on bottom padding
- Test: `app/test/calendar_layout_test.dart`

**Interfaces:**
- Produces:
  - `enum CalendarView { day, week, month }`
  - `DateTime weekStart(DateTime day)` (Monday 00:00 local), `DateTime monthGridStart(DateTime month)`
  - `({DateTime from, DateTime to}) periodRange(CalendarView view, DateTime selected)`: day → [day, day+1); week → [Monday, Monday+7); month → [grid start, +42 days)
  - `DateTime stepSelected(CalendarView view, DateTime selected, int step)`: ±1 day, ±7 days, month ± step selecting its first day
  - `bool isAllDay(Item item)`
  - `class TimedBlock { Item item; int start; int end; int drawnEnd; int column; int columns; }` (minutes from the day's local midnight)
  - `List<TimedBlock> layoutDay(List<Item> items, DateTime day)`
  - `class LaneSpan { Item item; int first; int last; bool before; bool after; int lane; }`
  - `List<LaneSpan> assignLanes(Iterable<Item> items, DateTime start, int days)` (moved out of `CalendarWeek`, same order: longer first, then ID)
  - `int openingMinute(List<DateTime> days, DateTime now, List<Item> items)`
  - `const minBlockMinutes = 44`

- [ ] **Step 1: Write failing tests** in `calendar_layout_test.dart`:
  - `periodRange gives a day, a Monday week and the six-week month`: selected Thu 2026-11-26 → day [26, 27), week [23, 30), month [2026-10-26, 2026-12-07).
  - `stepSelected moves a day, a week or a month`: day +1 → 27; week −1 → 19; month +1 from 26 Nov → 1 Dec.
  - `date-only and day-long items are all day`: `start_date` item true; 09:00–09:30 false; 2026-11-26T08:00 to 2026-11-27T08:00 true.
  - `a short item draws 44 minutes and keeps its start`: 09:00–09:15 → start 540, end 555, drawnEnd 584.
  - `overlapping drawn extents share columns`: Dentist 09:00–09:30, Call 09:15 (no end), Review 10:00–11:30 → Dentist col 0/2, Call col 1/2, Review col 0/1.
  - `splits an item across midnight`: 22:00 on 26th to 02:00 on 27th → on 26th start 1320 end 1440; on 27th start 0 end 120.
  - `a deadline-only item is a block at its deadline`: due 17:00 → start 1020, end 1020, drawnEnd 1064.
  - `opening minute follows now, the first item or 08:00`: today in days, now 08:40 → 460; not today, first item 09:00 → 510; empty → 480; now 00:20 → 0.
  - `lanes put the longer span first and continue across weeks` (existing month behaviour, now on `assignLanes`).
- [ ] **Step 2: Run** `toolchain/run flutter flutter test test/calendar_layout_test.dart` — expect compile failure (files missing).
- [ ] **Step 3: Implement** both files. `layoutDay`: segment = [max(begin, midnight), min(end ?? begin, next midnight)] in minutes, skip all-day items and items not occurring on the day; sort by start then longer first; clusters close when the next start ≥ the cluster's furthest `drawnEnd`; first free column whose last `drawnEnd` ≤ start. Change `CalendarWeek` to call `assignLanes`.
- [ ] **Step 4: Run** the new test and `test/calendar_test.dart test/calendar_colours_test.dart` — all PASS, month golden unchanged.
- [ ] **Step 5: Commit** `Add calendar period and time layout rules`.

### Task 2: Controller views

**Files:**
- Modify: `app/lib/application/calendar_controller.dart`
- Test: `app/test/calendar_views_test.dart`

**Interfaces:**
- Consumes: `CalendarView`, `periodRange`, `stepSelected`, `weekStart` (Task 1)
- Produces: `CalendarView view` (default month), `Future<void> setView(CalendarView v)`, `DateTime get now`, `DateTime get periodStart`, `List<DateTime> get periodDays` (week 7, day 1), `next()`, `previous()`, `goToday()`, `select()`, `openDay(DateTime day)` (select + day view + load). `month` stays the month of `selected` in month view.

- [ ] **Step 1: Write failing tests**:
  - `week view loads Monday to Monday and steps seven days`: now 2026-11-26 10:00, `setView(week)` → request (23 Nov, 30 Nov); `next()` → selected 3 Dec, request (30 Nov, 7 Dec).
  - `day view loads one day and steps one day`.
  - `switching view keeps the selected day`: select 18 Nov in month, `setView(day)` → periodStart 18 Nov; `setView(month)` → month November, selected 18 Nov.
  - `goToday keeps the view`.
  - `openDay selects the day and shows the day view`.
  - `a superseded week load is ignored` (PendingItems: complete the month request after the week request; items stay from the week).
- [ ] **Step 2: Run** — FAIL (no `setView`).
- [ ] **Step 3: Implement**; `load()` uses `periodRange(view, selected)`.
- [ ] **Step 4: Run** new and existing calendar tests — PASS.
- [ ] **Step 5: Commit** `Give the calendar controller day, week and month views`.

### Task 3: View row, period bar and extracted item card (month unchanged except Today)

**Files:**
- Create: `app/lib/ui/calendar_view_bar.dart` (`CalendarViewRow`, `CalendarPeriodBar`, `periodTitle(...)`), `app/lib/ui/calendar_item_card.dart` (`CalendarItemCard`, from `_entry`, owns its expanded state, `initiallyExpanded`), `app/lib/ui/calendar_month_view.dart` (grid + agenda)
- Modify: `app/lib/ui/calendar_screen.dart` (compose), `app/test/goldens/calendar.png`
- Test: `app/test/calendar_test.dart`, `app/test/calendar_views_test.dart`

**Interfaces:**
- Consumes: controller (Task 2)
- Produces: `CalendarViewRow({required CalendarView view, required ValueChanged<CalendarView> onView, required VoidCallback onToday})`; `CalendarPeriodBar({required String title, required String subtitle, required String unit, required VoidCallback onPrevious, onNext})`; `({String title, String subtitle}) periodTitle(CalendarView view, DateTime selected)`; `CalendarItemCard({required Item item, required CalendarController controller, CaptureRepository? sourceRepository, LinkLauncher? linkLauncher, bool initiallyExpanded = false})`.

- [ ] **Step 1: Write failing tests**: `period titles` (week `23–29 Nov`/`2026`, `30 Nov – 6 Dec`/`2026`, `29 Dec – 4 Jan`/`2026–2027`, day `Thursday`/`26 Nov 2026`, month `November`/`2026`); `the view row has Day, Week and Month and Today` (each 44 px high; selected segment has Signal fill; tapping Week calls the controller); update `screen shows the month…` to find `Today` in the view row (not beside the agenda date).
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement**; segments are `Semantics(button, selected)` wrappers around 44 px `InkWell`s with Edge borders, Panel fill, 14 px bold Muted text; selected Signal fill, White text. 16 px between row parts and above each row.
- [ ] **Step 4: Run** tests; regenerate `goldens/calendar.png` with `--update-goldens`, open it and compare to `docs/mockups/calendar.png` (view row present, agenda header without Today, nothing else moved).
- [ ] **Step 5: Commit** `Add the Day, Week and Month switch and move Today into it`.

### Task 4: Time grid, Day view and item sheet

**Files:**
- Create: `app/lib/ui/calendar_time_grid.dart` (`CalendarTimeGrid`, hour labels, blocks, now line), `app/lib/ui/calendar_day_view.dart`, `app/lib/ui/calendar_item_sheet.dart`
- Modify: `app/lib/ui/calendar_screen.dart`, `app/lib/ui/tokens.dart` (`CalendarTokens.hourHeight = 60, hourColumn = 36, gridTop = 8, gridBottom = 44`)
- Test: `app/test/calendar_views_test.dart`, golden `app/test/goldens/calendar-day.png`

**Interfaces:**
- Consumes: `layoutDay`, `isAllDay`, `openingMinute`, `CalendarItemCard`
- Produces: `CalendarTimeGrid({required List<DateTime> days, required List<Item> items, required DateTime now, required double initialOffset, ValueChanged<Item>? onItem, ValueChanged<DateTime>? onDay, ValueChanged<double>? onScroll, bool detailed = true})`; `showCalendarItemSheet(BuildContext, {required CalendarController controller, required String itemId, CaptureRepository?, LinkLauncher?})`.

- [ ] **Step 1: Write failing tests**:
  - `a day block starts at its minute and lasts its length`: Dentist 09:00–09:30 → block top − grid top = 540 + 8, height 44; Team review 10:00–11:30 → height 90.
  - `overlapping blocks sit side by side`: Dentist and Call share widths (each half of the column).
  - `a deadline block says Due`: `Due 17:00` text and semantics `Due 17:00, Pay rent`.
  - `all-day items sit above the grid and open the sheet`: a 44 px bar `All day, Trip`.
  - `the day opens at the first item`: ScrollController offset 510 for a non-today day with Dentist.
  - `the now line sits at the current minute on today` (now 10:00 → top 608) and is absent on other days.
  - `tapping a block opens its card, expanded`; `a colour change shows in the open sheet`; `delete from the sheet closes it`.
  - `an empty day says Nothing planned.`
  - Golden `calendar-day.png` at 412 × 892.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement**. Fixed top (header, rows, all-day area capped at 96 px with its own scroll), `Expanded` grid scroll. Blocks: 28 % colour over Panel, 2 px left edge, 4 px padding, 12 px title (wraps in Day) then Muted time/location when the height allows. Now line: 1 px Text + 8 px square, refreshed by a one-minute `Timer` only while a shown day is today; cancelled on dispose.
- [ ] **Step 4: Run** tests; create the golden, open it, compare with `docs/mockups/calendar-week-day.png` phone 2.
- [ ] **Step 5: Commit** `Add the day view: a minute-by-minute time grid and an item sheet`.

### Task 5: Week view

**Files:**
- Create: `app/lib/ui/calendar_week_view.dart` (day-header row, all-day lanes, grid in week mode)
- Test: `app/test/calendar_views_test.dart`, golden `app/test/goldens/calendar-week.png`

**Interfaces:**
- Consumes: `CalendarTimeGrid(detailed: false, onDay: ...)`, `assignLanes`, `controller.openDay`

- [ ] **Step 1: Write failing tests**: `the week shows Monday to Sunday with today and the selection`; `week blocks show one line and take no taps`; `tapping a day column opens that day` (semantics `Thursday 26 Nov, 2 items, Dentist, Team review`); `week all-day lanes continue past the week edge`; `seven columns keep 44 px at 360 px wide`; golden `calendar-week.png`.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement**; columns = (content width − 36) / 7; gutters shrink first as in month.
- [ ] **Step 4: Run** tests; inspect the golden against mockup phone 1.
- [ ] **Step 5: Commit** `Add the week view`.

### Task 6: Swipe between periods

**Files:**
- Create: `app/lib/ui/period_swipe.dart` (`PeriodSwipe`)
- Modify: month, week and day views to wrap their period content
- Test: `app/test/calendar_views_test.dart`

**Interfaces:**
- Produces: `PeriodSwipe({required DateTime period, required VoidCallback onNext, required VoidCallback onPrevious, required Widget child})`; slide direction from comparing the new and old `period`.

- [ ] **Step 1: Write failing tests**: `a left swipe on the month grid shows the next month`; `a right swipe on the week shows the previous week`; `a short slow drag does nothing` (40 px over 1 s); `a vertical drag scrolls and keeps the period`; `a swipe on the month agenda does nothing`; `swiping the day keeps the time in view` (offset unchanged after next day); `the new period slides in over 200 ms unless motion is reduced`.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement** with `GestureDetector.onHorizontalDragUpdate/End` and an `AnimatedSwitcher` keyed by period (`SlideTransition`, `Curves.easeOut`, `Duration.zero` when `MediaQuery.disableAnimationsOf`). Each period's grid owns its `ScrollController(initialScrollOffset: lastOffset)`; the view keeps `lastOffset` from `onScroll`. View entry and Today reset the offset with `openingMinute`.
- [ ] **Step 4: Run** all Flutter tests, analyze, format.
- [ ] **Step 5: Commit** `Swipe between days, weeks and months`.

### Task 7: Browser scenario, documents, version

**Files:**
- Modify: `toolchain/calendar-check.cjs` (after the month checks: tap Week, check `23`–`29` style header semantics for the item's week and the day-column button; tap it to open Day, check the block `10:00, Call plumber` semantics; tap Next day; swipe right with the mouse on the grid and check the day returns), `toolchain/AGENTS.md`
- Modify: `docs/calendar-spec.md`, `docs/screens.md`, `docs/foundation.md`, `brand/index.html`, `docs/mockups/AGENTS.md`, `app/lib/ui/AGENTS.md`, `app/lib/application/AGENTS.md`, `app/lib/domain/AGENTS.md`, `app/test/AGENTS.md`, `docs/evidence/calendar-week-day.md` (new), `docs/evidence/AGENTS.md`, `HANDOFF.md`, `app/pubspec.yaml` (0.15.0+43)
- [ ] **Step 1:** Extend the browser scenario. Run it once against a release web build from before Task 3 to see it fail on `Week`, then build release web from this branch and run `toolchain/calendar-local-check`: PASS. Record both outputs.
- [ ] **Step 2:** Update the documents; render the brand guide at 1280 and 390 px and check the calendar example.
- [ ] **Step 3:** Run `toolchain/check` — exit 0.
- [ ] **Step 4: Commit** `Document calendar week and day views and check them in the browser`.
