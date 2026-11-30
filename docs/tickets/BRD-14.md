# BRD-14: Retry banner for errors it cannot retry

Kind: Bug. Severity: Low. Status: Done.

## Problem

The banner offers Retry (a reload) for failed adds and moves too, which does not retry them.

## Evidence

Code reading.

## Fix

Offer Retry only for load failures; show action failures without Retry.

## Verification

`toolchain/check` exited 0 on 30 November 2026. Controller and screen tests cover Retry for a load failure and no Retry for action failures.
