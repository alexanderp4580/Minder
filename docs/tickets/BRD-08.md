# BRD-08: Tasks cannot be edited on the board

Kind: Gap. Severity: Medium. Status: Done.

## Problem

The task sheet can move and delete but not rename or change notes or priority. Editing needs chat.

## Evidence

Product review.

## Fix

Add Edit to the task sheet: title, notes and priority. A direct, version-checked, audited server command; no chat entry.

## Verification

On 30 November 2026, the full local suite exited 0 (330 Flutter tests). `board_screen_test.dart` covers editing title, notes and priority, blank-title prevention, Cancel and conflicts. A new failing test reproduced an unchanged Save sending an empty edit; Save now requires a changed field, and notes-only edits enable it. The focused screen suite passed 25/25 after the fix.
