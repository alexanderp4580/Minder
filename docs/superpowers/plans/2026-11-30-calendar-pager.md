# Calendar Pager Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Periods move like a pager: the page follows the finger, the next period shows with its items while dragging, and a release snaps. Arrows and Today slide the same pager.

**Architecture:** The controller loads the previous, current and next periods (three requests, each within the server's 62-day limit) and merges them by item ID. The month, week and day views draw a period passed to them instead of reading the controller's period. `PeriodPager` wraps a `PageView` with a far origin page; page `origin + n` is the period `n` steps from the anchor it started with. It reports a settled page to the controller and follows controller changes (arrows, Today) with an animated page change. In the month view it takes the height of its pages, blended by the drag position.

**Tech Stack:** Flutter `PageView`, `PageController`, `RenderProxyBox`.

**Spec:** Owner request 2026-11-30 ("like a pager, not a fake slide then load in"), approved with preloading. Contract: `docs/calendar-spec.md`; design: `docs/superpowers/specs/2026-11-29-calendar-week-day-design.md` (Swipe section).

## Global Constraints

- Server item ranges stay at most 62 days per request.
- Reduced motion: arrows and Today change the page at once; dragging still follows the finger.
- The month agenda takes no swipes. Vertical scrolling wins when the finger first moves vertically.
- Every page of a week or day pager opens at the same hours (`_gridOffset`).
- No ellipsis; no new colours; existing 44 px targets stay.

## Review Focus

- Today in the week view on another weekday of the shown week: the pager must not move and must not overwrite the selected day.
- A drag that ends below half a page and slowly must return to the same period and send no load.
- A failed neighbour request shows the error like a failed current request.
- Back from a day restores the week's scroll position (already fixed on this branch).
- Text at 1.3x: the month page height follows the measured page, not a fixed height.

---

### Task 1: Period arithmetic

**Files:** Modify `app/lib/domain/calendar_period.dart`; Test `app/test/calendar_layout_test.dart`

**Interfaces:**
- Produces: `List<DateTime> periodDays(CalendarView view, DateTime anchor)`; `int periodOffset(CalendarView view, DateTime from, DateTime to)` (whole periods from the period holding `from` to the one holding `to`).

- [x] Test `periodOffset counts days, weeks and months between periods`: day 26→28 Nov is 2; week of Thu 26 Nov → Mon 7 Dec is 2, Sun 29 Nov → Mon 23 Nov is 0; month Nov 2026 → Feb 2027 is 3, → Oct 2026 is -1. `periodDays(week, 26 Nov)` is 23–29 Nov.
- [x] Run red, implement, run green.

### Task 2: Controller loads three periods

**Files:** Modify `app/lib/application/calendar_controller.dart`; Tests `app/test/calendar_views_test.dart`, `app/test/calendar_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces: `DateTime get anchor` (month for Month, else selected); `Future<void> showPeriod(DateTime anchor)`; `periodDays` from Task 1. `load()` requests current, previous, next (in that order) and merges by ID.

- [x] Test `a load fetches the current, previous and next periods`: week view on 26 Nov requests (23 Nov–30 Nov), (16–23 Nov), (30 Nov–7 Dec); an item returned by two ranges appears once in `items`.
- [x] Update range assertions that read `requests.last`/`single` to read the current range (first of each three). Superseded-load tests complete the second load's three requests.
- [x] Run red, implement, run green.

### Task 3: Views draw a given period

**Files:** Modify `calendar_month_view.dart` (`CalendarMonthGrid.month`), `calendar_week_view.dart` (`CalendarWeekView.anchor`), `calendar_day_view.dart` (`CalendarDayView.day`)

- [x] Existing view tests stay green (refactor; no behaviour change).

### Task 4: PeriodPager

**Files:** Create `app/lib/ui/period_pager.dart`; Delete `app/lib/ui/period_swipe.dart`; Modify `calendar_screen.dart`; Tests `calendar_views_test.dart`

**Interfaces:**
- Produces: `PeriodPager({required CalendarView view, required DateTime anchor, required ValueChanged<DateTime> onPage, required Widget Function(BuildContext, DateTime) builder, bool fitHeight = false})`.

- [x] Tests (replace the slide tests): `a drag shows the next month beside the current one under the finger` (mid-drag -150 px: both grids present, the next grid's left edge 150 px left of the viewport's right); `a released drag settles on the next week and loads it`; `a short slow drag springs back`; `the arrows slide the pager` (mid-animation both pages present); `Today on another day of the shown week keeps the page and the selection`; `while dragging, the month height blends between both months`; `the neighbour page shows its items before the drag ends`; `every week page opens at the same hours`.
- [x] Run red, implement, run green; update goldens only if pixels change, and inspect them.

### Task 5: Docs, checks, release

- [x] Update the calendar spec, the design spec Swipe section, `app/lib/ui/AGENTS.md`, `app/lib/application/AGENTS.md`, `app/test/AGENTS.md`, the handoff and the evidence.
- [x] `toolchain/check` exit 0; release web; six browser scenarios exit 0 (the calendar scenario's swipe passes the pager).
