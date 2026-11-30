# BRD-03: Real-model board coverage is narrow

Kind: Verification. Severity: Medium. Status: Done.

## Problem

The board check covers three phrases and one task. It does not cover several tasks, a task named by part of its title, ambiguity between two similar tasks, or finishing a task.

## Evidence

Reading toolchain/real-model-board-check.

## Fix

Add scenarios: three tasks and 'I started the dentist call'; two similar tasks must produce a question, not a guess; 'I finished it' completes the right task. Run several times.

## Verification

`tokencrypt run --with openrouter_minder_token -- toolchain/real-model-board-check 3` exited 0 on 30 November 2026: 9/9 scenarios passed across three repetitions, including partial titles, ambiguity, clarification and completion. Total recorded scenario cost: $0.0101.

The final server with default caching disabled also passed the three board scenarios (3/3, $0.0130) and preparation (1/1, nine calls, $0.0247).
