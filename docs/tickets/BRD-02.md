# BRD-02: Re-verify agent flows after ID-free history and server-side versions

Kind: Verification. Severity: High. Status: Done.

## Problem

The history change (no entry, change or undo IDs) and `useCurrentVersion` affect every agent flow. The real-model preparation check passed 1 of 4 runs on that code, and the failures coincided with OpenRouter 402 credit errors. It was not rerun after the top-up.

## Evidence

Preparation check run results; baseline comparison.

## Fix

Rerun the preparation, multi-proposal and board real-model checks on the final code; record the pass counts. Fix any regression.

## Verification

On 30 November 2026, `real-model-agent-check --preparation` passed three runs (forwarded and pasted reviews, confirmation, notification schedule, post-confirm chat correction); costs $0.0128, $0.0107 and $0.0097. `real-model-multi-check.py 3` passed 3/3. `real-model-board-check 3` passed 9/9 scenarios. Preparation fixtures now derive future dates from the runner instead of requiring past choices.

The final server with default caching disabled also passed the three board scenarios (3/3, $0.0130) and preparation (1/1, nine calls, $0.0247).
