# Go quality migration implementation plan

> Executed inline with executing-plans. The owner requested completion of the existing Go migration and fixes, then authorized its release. The work is merged into `main`.

**Goal:** Turn the saved Go quality trial into repeatable checks, fix actionable defects and keep current application contracts.

**Architecture:** Retain the Go packages, SQLite schema and Flutter API. Add pinned golangci-lint and govulncheck through the container runner. Separate validation and orchestration responsibilities where production complexity exceeds 20.

**Tech stack:** Go, SQLite, golangci-lint 2.15.0, govulncheck 1.10.0, standard-library Python.

**Spec:** Existing package DOX contracts and the owner's request to complete the saved `.local/go-quality` trial. This is tooling and maintenance of existing behavior, with no new product flow.

## Constraints and review focus

- Preserve wire spelling, validation ordering, source retention, transaction atomicity, reminder behavior and privacy.
- Update Go and affected modules to supported fixed versions reported by the vulnerability database. Pin the runner and production builder consistently.
- Check test setup errors; explicit ignored cleanup errors need reasons. Do not baseline production defects.
- Gate production cyclomatic complexity at 20. Test assertions remain readable without an artificial branch-count gate.
- Check SQL iteration errors before success, and distinguish missing optional rows from database failures.
- A failed tool, missing/corrupt report or vulnerability database failure must fail the quality command. Reports stay ignored and must be fresh.

### Task 1: Reproduce and fix boundary defects

- [x] Review the saved lint baseline and capture a fresh race-test baseline. Add failing regression tests for reproduced persistence/error-boundary failures.
- [x] Fix row iteration and ignored SQL errors, wrapped sentinel comparisons, invalid provider JSON and dead test assignment. Preserve intended tool-level errors.
- [x] Run focused tests and inspect error handling; retain migration SQL unchanged.

### Task 2: Resolve reviewed lint and complexity findings

- [x] Check fixture writes and reads. Explain deliberate best-effort cleanup at the call or narrow shared rule.
- [x] Extract production validation, MIME traversal and worker responsibilities until complexity is at most 20; run existing behavior tests before and after.
- [x] Run lint with no findings and Go race tests.

### Task 3: Pin tools and vulnerability fixes; enforce gates

- [x] Update pinned SDK and affected dependencies; run module verification and vulnerability scan.
- [x] Add `toolchain/go-quality-check` and `server/.golangci.yml`, integrate into `toolchain/check`, and keep fresh reports in `.local/quality/go`.
- [x] Add checker regression tests for findings, missing/malformed reports, tool failures and timeouts. Exercise real seeded lint and vulnerability controls and remove probes.

### Task 4: Verify and finish

- [x] Run full `toolchain/check`, release web and existing browser scenarios against the changed server.
- [x] Review the full diff inline, update nearest DOX contracts, evidence and handoff. The owner authorized merging into `main`, deployment, a new APK and old-branch removal after review.

## Execution ledger

- Initial state: clean `go-quality` at `88ca2ca`; Flutter quality migration is the parent change. Saved trial contains 321 findings; saved race suite passed. Main checkout is outside the session's audit directory.
- Execution stays inline under the repository's explicit no-subagent preference. Existing feature branch provides the migration boundary; do not create another checkout.

- Tasks 1–3 complete: archived trial reviewed, fresh baseline race tests passed, row/Firebase regressions failed before fixes, zero lint findings after fixes, updated modules verified and no reachable scanner findings. Checker regressions and isolated real positive controls passed.
- Review choice: self-review inline under the repository no-subagent preference. Test complexity excludes assertion counts; the production limit remains 20. Private reports and fixture data stay ignored.

- Task 4 complete: final `toolchain/check` exited 0 (334 Flutter tests, Go race/vet, quality, format, architecture, DOX and tool regressions); release web and all six browser scenarios exited 0. Inline review found no remaining critical/important issues. DOX and handoff updated; The initial review handoff preserved `go-quality`; the owner then authorized the 0.16.1 release.

- Release complete: owner-authorized merge and push to `main` at `fd27ac2`, fresh merged checks passed, signed 0.16.1 APK delivered as Telegram message 2249, Coolify deployment `ku0fgbut8xqf5nnd1nkto0su` finished and read back running:healthy. Both merged quality branches deleted; origin retains only main.
