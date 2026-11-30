# BRD-11: Two near-identical delete interfaces

Kind: Code quality. Severity: Medium. Status: Done.

## Problem

`ItemDeleter` (application) and `ItemDeletion` (domain) overlap with different signatures.

## Evidence

Code reading.

## Fix

One interface. Controllers implement `ItemDeletion`; the delete dialog uses it.

## Verification

`toolchain/check` exited 0 on 30 November 2026. Board and calendar delete widget tests pass through the shared domain `ItemDeletion` interface.
