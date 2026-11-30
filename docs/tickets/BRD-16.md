# BRD-16: real-model-board-check script clutter

Kind: Code quality. Severity: Low. Status: Done.

## Problem

Inline imports inside functions and a debug branch that copies traces to /tmp.

## Evidence

Code reading.

## Fix

Move imports to the top, keep one clear failure printout.

## Verification

`real-model-board-check 3` exited 0 on 30 November 2026 (9/9). The script has top-level imports, concise failure output and no trace-copy debug branch.
