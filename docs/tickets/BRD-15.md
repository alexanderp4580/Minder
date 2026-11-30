# BRD-15: Card layout cost and accessibility

Kind: Code quality. Severity: Low. Status: Done.

## Problem

Cards use IntrinsicHeight inside a list, and the tappable card has no accessibility hint.

## Evidence

Code reading.

## Fix

Draw the colour stripe as a border so no intrinsic pass is needed; add a button hint to the card.

## Verification

`toolchain/check` exited 0 on 30 November 2026. Board widget tests and its golden pass; code review confirms a border stripe without `IntrinsicHeight` and the task-detail accessibility hint.
