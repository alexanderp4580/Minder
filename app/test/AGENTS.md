# Purpose

Flutter behaviour and rendering checks.

# Ownership

Controller tests, HTTP/native boundary tests, auth tests and goldens.

# Local Contracts

Use domain values or wire fixtures at the boundary under test. Tests own their repositories.
Golden files capture the current chat/calendar rendering. Do not update them to hide a regression.
Header parity tests compare the real Chat/Calendar headers at 320, 412 and 1280 px, reject presence/status text and header buttons, and check the fading rule (1 px, left to right). Chat tests check the composer spacing above the bar.
`chat_sync_progress_test.dart` covers HTTP responses arriving before earlier preview/question events, recovery after an in-flight poll, and Working during email processing without losing normal chat waiting or scrolling out of view.
`chat_test.dart` covers bottom following through keyboard opening, sending and stepped keyboard dismissal, plus reading-position preservation and resumed following.
`bottom_nav_test.dart` covers the bar: items, centring, selected state, 56 px targets and keyboard hiding.
Calendar spacing tests check the 8 px week gap, inset selection, Today placement and 320 and 360 px scrolling layouts with enlarged text.
Orbital tests cover the artwork keeping its size while the keyboard opens and closes inside a Scaffold, and following a real size change; they also cover the 68.571 s highlight loop, ease in and out, highlight movement with a pixel-stable artwork layer, distinct scenes, stable foreground builds, reduced motion and lifecycle pauses. Screen goldens use reduced motion for deterministic captures.
`native_auth_probe.dart` is an emulator-only callback probe.

Connection status tests cover the grace period, the header icon, recovery, no banner for background drops, the restored composer text after a failed send (also with newer typed text), a server refusal message without Retry, a dropped event stream (icon only, no message), a background message that clears after a good sync, and removal of deleted cards. Calendar tests cover the 44 px Delete control, its preview dialog, Confirm, Keep it and Back. A chat test covers Retry on the newest error entry only. `review_composer_test.dart` checks one neutral composer, review-context requests, immediate option suppression in flight, fresh-question recovery and refused-send restoration. Question tests (`question_view_test.dart`) cover the found-items card, parsed English details without raw evidence, duration fallback choices without replacing supplied day/night choices, accessible booking references, targeted inline quick replies and typed replies through ChatController. Task detail tests distinguish Scheduled, Deadline and the effective explicit Notification. Preview card tests (`preview_card_test.dart`) cover the title once, inline timezones, units, labels, notes through the chat Markdown renderer (bold, lists, tappable links) and reminder chips. Capture tests cover source evidence, typed authenticated attachment bytes, targeted answers while normal chat waits, Do nothing and zero-item wording, and hotel-night overlap without checkout.


`item_details_test.dart` covers label/value wire compatibility, calendar rows and literal preview values. `preview_card_test.dart` also verifies that meeting links launch from pending previews.

`booking_details_test.dart` covers legacy conflicts, calendar Ref lines, leading zeros beyond the note cap and typed dial targets. Calendar tests cover separate contact/reference rows from both typed JSON and older notes.

`links_test.dart` covers adjacent phone labels, non-breaking spaces, optional international trunk markers, leading-zero numeric references, Dutch/international numbers, booking references, dates, punctuation, overlapping links and encoded maps queries. `link_launcher_test.dart` covers the scheme/target boundary and platform failures. Calendar tests cover zone labels, expandable rows, maps and note links, the event `at start` Reminders row (absent for tasks), and 320 px layouts at 1.4× text. `preview_card_test.dart` covers the separated Confirmed footer and its narrow-screen golden.

Offer card tests (`offer_card_test.dart`) cover wire options, the card and its two buttons, the exact text a tap sends, buttons only on the newest offer, waiting buttons and plain minder entries.

Calendar views: `calendar_layout_test.dart` (period ranges and steps, all-day rule, minute blocks, overlap columns, midnight split, opening minute, lanes), `calendar_views_test.dart` (controller views, the view row, period titles, the day grid, whole-line block text, the item sheet, the week columns and headers, Back to the week, hour labels at 1.3x text, no ellipsis, the pager (finger and mouse drags, spring back, neighbour items, same hours, blended month height, arrows and Today) and the week/day zoom); `FakeItems.current` is the current period of the latest three-request load and `PendingItems.completeLoad` ends one with goldens `calendar-day.png` and `calendar-week.png`. `calendar_fakes.dart` holds the calendar fakes and font loading; `FakeItems` returns overlapping items like the server.

Board tests: `board_api_test.dart` (routes, wire, conflict flag), `board_controller_test.dart` (load, move, Undo, busy, conflict, add, delete, disposal) and `board_screen_test.dart` (narrow tabs, wide columns, card buttons, move and Undo, add field, empty and error states, task sheet, versioned editing, disabled unchanged Save, notes-only edits, delete dialog, the bar and 320 px at 1.4× text). `board_sync_test.dart` checks chat-cursor and app-resume refresh, including disposal. `board_fakes.dart` holds the shared fake repository. Bottom bar tests cover three equal items and enlarged text.

`wire_test.dart` covers optional item defaults, date-only values, legacy and structured questions, typed nested capture metadata, unknown candidate states and malformed nested objects. The standalone `native_auth_probe.dart` uses no Riverpod and has a line-level `missing_provider_scope` exception; the app entry point remains checked.

# Work Guidance

Assert user-visible results and lifecycle effects rather than private method calls.

# Verification

`toolchain/run flutter flutter test`. Run analyze and dart format after changes.

# Child DOX Index

None.
