# BRD-12: Board rules are duplicated

Kind: Code quality. Severity: Medium. Status: Done.

## Problem

The SQL read copies `OnBoard`, status strings are scattered through Go, and `domain.Placement` returns UI words. A sample-data test is the only guard.

## Evidence

Code reading.

## Fix

Status constants in the domain; typed placement constants; an exhaustive equivalence test over every combination of status, kind, recurrence and date fields between the SQL read and the Go filter.

## Verification

`toolchain/check` exited 0 on 30 November 2026. `TestBoardReadMatchesTheGoRulesForEveryCombination` compares the SQL read and domain rules across 1,536 combinations on real temporary SQLite.
