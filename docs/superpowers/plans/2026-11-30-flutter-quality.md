# Flutter quality checks implementation plan

> Execute inline with the executing-plans skill. The owner approved the audited recommendation and fixing actionable findings on 30 November 2026.

**Goal:** Make Flutter safety, complexity and unused-code checks repeatable, fix their actionable findings and preserve intended behavior.

**Architecture:** Keep the existing domain/application/data/UI boundaries and architecture checker. Use Flutter's baseline plus selected safety rules from the VGA trial, DCL for selected rules, complexity and unused-code checks, and the native Riverpod plugin. Do not introduce a second application architecture.

**Tech stack:** Dart 3.13.5, Flutter 3.47.6, DCL 4.4.5, Riverpod lint 3.2.0, Python checker tests.

**Spec:** The owner's approved recommendation: selected DCL rules and complexity reports; existing architecture enforcement; selected VGA safety rules rather than its full style preset. The trial is preserved outside the repository in the session workspace's `flutter-audit/REPORT.txt`. This bounded integration has no separate architectural spec.

## Constraints and review focus

- Preserve UI appearance, wire spelling/defaults, unknown-enum handling, lifecycle behavior and existing runtime dependency versions.
- No baseline file or blanket directory suppression of existing findings. Give narrow, documented exceptions to platform-selected functions, retained wire metadata and the independent non-Riverpod probe.
- Do not split classes solely to lower method counts. Fix the reviewed formatting/parsing responsibilities and keep metrics meaningful.
- Conditional imports and exports remain guarded by the existing checker; test valid imports and both bypass cases.
- Gates must fail on tool errors and configured findings, retain readable reports, and be exercised with positive controls.

## Tasks

- [x] 1. Add audit-proven tool versions and curated analyzer/DCL configuration. Record findings before fixes; preserve runtime dependency versions.
- [x] 2. Fix safety/type warnings, stale calendar tokens and unused parameter. Preserve retained data/platform contracts with declaration-level explanations.
- [x] 3. Reduce reviewed JSON/preview/chat/capture complexity by extracting responsibilities, with focused existing behavior tests and added boundary cases before refactoring.
- [x] 4. Add a reusable Flutter quality command to toolchain/check. Gate selected lint and complexity violations, unused declarations/files and analyzer findings; keep generated reports ignored.
- [x] 5. Add regression controls for conditional imports, re-exports and quality-gate failures. Run the controls against the actual tools, then remove the temporary fault files.
- [x] 6. Run full checks, release web and relevant browser scenarios; review the diff inline, update owning DOX contracts, evidence and handoff, commit the clean feature branch.

## Acceptance

`toolchain/check` passes with the new quality command included. Selected Dart/DCL/Riverpod findings are fixed or have narrow justified exceptions. Reviewed complexity hotspots meet the configured threshold without changing outputs. Seeded violations make the appropriate gate fail. Release web and browser behavior checks pass. The owner authorized merging and deploying this slice with the Go quality work in 0.16.1, sending the new APK and removing the old branches.
