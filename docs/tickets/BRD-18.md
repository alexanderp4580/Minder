# BRD-18: No device-level check; three UI bugs reached the owner

Kind: Verification. Severity: High. Status: Done.

## Problem

The owner found the keyboard background resize, the repeating Undo bar and the mismatched composer within minutes on a phone. Widget and web tests could not see them.

## Evidence

Owner report.

## Fix

Add widget tests for the inset, navigator and shared-composer cases (done for the three bugs). Try a disposable-emulator smoke run for the Board; if the emulator cannot run here, record that plainly.

## Verification

On 30 November 2026 a disposable Android 15 x64 emulator booted with KVM. A local-auth debug APK against a throwaway SQLite server passed native keyboard add, Start, Undo, Done, Reopen, a board change while backgrounded followed by resume refresh, Calendar/Board navigation and Undo dismissal. Widget regressions also pass in the 330-test suite. `toolchain/android-board-check.py` preserves the smoke scenario; this is emulator evidence, not owner-phone approval.
