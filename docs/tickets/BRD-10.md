# BRD-10: board_screen.dart does too much

Kind: Code quality. Severity: Medium. Status: Done.

## Problem

393 lines in one State class: layout, tabs, snackbar, add field, page-controller management; about 8 levels of nesting; side effects (`_pages.dispose()`, `_wasWide`) inside a LayoutBuilder; both `_messenger` and `ScaffoldMessenger.of(context)` in use.

## Evidence

Code reading.

## Fix

Split into small widgets (tabs, column, add row, banner, narrow and wide layouts). Narrow layout owns its page controller. No behaviour change; tests stay green.

## Verification

`toolchain/check` exited 0 on 30 November 2026. Board widget tests cover narrow/wide layouts, tab preservation and the board golden. Page controllers are owned by the narrow layout.
