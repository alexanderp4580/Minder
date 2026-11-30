# BRD-05: Production runs an unmerged branch; five deploys in one day

Kind: Process. Severity: Medium. Status: Done.

## Problem

Production runs `guided-email-review`, `main` is behind, and the board shipped as app 0.14.0 to 0.14.3 with five deploys.

## Evidence

git log, HANDOFF.

## Fix

Keep all shipped work in `main`, batch the board cleanup into one release and record the deployment source and rollback pin. The owner explicitly requested all work merged on 30 November 2026.

## Verification

`git merge-base --is-ancestor guided-email-review main` and `git merge-base --is-ancestor 22f928f main` exited 0 on 30 November 2026. Coolify read-back reports branch `main`, source `22f928f`, running:healthy. Board cleanup release and deployment evidence is recorded in `HANDOFF.md`.
