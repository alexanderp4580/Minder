# BRD-06: Board is stale after the app resumes

Kind: Bug. Severity: Medium. Status: Done.

## Problem

The board refreshes on navigation and on chat entries only. After the phone sleeps or the app is backgrounded it shows old data until the owner switches tab.

## Evidence

Reading main.dart and BoardChatSync.

## Fix

Refresh the board silently when the app returns to the foreground. Test with a lifecycle change.

## Verification

`toolchain/check` exited 0 on 30 November 2026. `board_sync_test.dart` verifies resume refresh and disposal. The lifecycle observer lives in UI, preserving the application boundary.
