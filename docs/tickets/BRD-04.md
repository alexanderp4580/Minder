# BRD-04: Prompt-cache cost is unmeasured for real usage

Kind: Cost. Severity: High. Status: Done.

## Problem

Cache entries last 5 minutes by default and writes cost about 25% extra. A typical chat turn is one model call, so it cannot read its own write. The measured saving came from back-to-back 3-call runs. Sparse use may cost more.

## Evidence

Pricing model plus the board-check runs.

## Fix

Measure cost per single-call turn with caching off, on with a gap shorter than 5 minutes and on with a gap longer than 5 minutes. Make the mode configurable (off, 5m, 1h) with validation, and choose the default from the measurements.

## Verification

On 30 November 2026, isolated single-call measurements recorded provider costs (USD):

| Mode | Gap | First call | Second call | Cached tokens |
|---|---:|---:|---:|---|
| off | 0 s | 0.001797100 | 0.001768600 | 0, 0 |
| 5m | 2 s | 0.002276650 | 0.000303060 | 0, 16566 |
| 5m | 330 s | 0.002217525 | 0.002222775 | 0, 0 |
| 1h | 2 s | 0.003491500 | 0.000361250 | 0, 16565 |

Commands: `real-model-cache-check off 0`, `5m 2`, `5m 330`, `1h 2`, each through TokenCrypt. Each measurement uses a unique synthetic prefix through a loopback provider relay, so other checks cannot warm it. An earlier shared-prefix run was contaminated and excluded.

Sparse 5-minute use cost about 25% more than no caching; closely spaced calls saved tokens. The default is now `off`, with validated `5m` and `1h` opt-ins. Configuration and provider-mode tests pass; the complete local suite exited 0.
