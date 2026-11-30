# BRD-09: The board hides things without saying so

Kind: Gap. Severity: Low. Status: Done.

## Problem

Dated tasks live on the calendar and done tasks older than 14 days disappear. Nothing on the screen says so.

## Evidence

Product review.

## Fix

Say it in the UI: a line about dated tasks under To pick up and about the 14-day window under Done.

## Verification

`board_screen_test.dart` verifies the calendar-placement and Done-retention footer text; `toolchain/check` and the compiled-web Board scenario exited 0 on 30 November 2026.
