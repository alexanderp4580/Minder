# BRD-07: Undo does not restore the completion time

Kind: Bug. Severity: Low. Status: Done.

## Problem

Undo is a move back. Undoing a Reopen moves the task to Done with a new completed_at, which changes its place in the Done column. Undoing a move to Done and then reopening can also drop a reminder time that had passed.

## Evidence

Reading command.MoveTask.

## Fix

Let the Undo move carry the previous completed_at so the task returns to its old place; document that a passed reminder time is not restored, because restoring it would notify again.

## Verification

`toolchain/check` exited 0 on 30 November 2026. Server, API and controller tests cover restoring the original Done completion time and refusing invalid restore times. Reopening still clears an expired reminder to avoid notifying again.
