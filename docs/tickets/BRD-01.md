# BRD-01: Stuck loading bar after a superseded load

Kind: Bug. Severity: High. Status: Done.

## Problem

The reload after a move or add bumps the request counter, so a slower load() returns early and never sets loading=false. The progress bar stays on and the empty-state text stays hidden until the next load.

## Evidence

Proved by a failing controller test (loading stayed true).

## Fix

load() ends its loading state whenever it is superseded; refresh and reload never leave loading set. Test first.

## Verification

`toolchain/check` exited 0 on 30 November 2026 (330 Flutter tests). `board_controller_test.dart` covers superseded loads and two loads in flight.
