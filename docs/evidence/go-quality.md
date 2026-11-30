# Go quality migration

Local verification on 30 November 2026, on `go-quality` based on `88ca2ca`. The saved trial in `.local/go-quality/` reported 321 findings. This slice completes the Go checks alongside the parent Flutter quality work.

## Checks and fixes

`toolchain/go-quality-check` runs golangci-lint 2.15.0, module verification and govulncheck 1.10.0 through the pinned Go 1.27.4 container. The production Docker builder uses the same image digest. Runtime updates are `golang.org/x/net` 0.46.0 to 0.62.0 and its `x/text` dependency 0.30.0 to 0.43.0. Other runtime dependencies keep their versions. No SQLite schema or API shape changes.

The lint gate includes correctness checks in production and tests. Production cyclomatic complexity must be at most 20; test assertion counts are excluded only from this metric. Validation, date-only recurrence, legacy booking labels, review candidate checks, preparation transactions and MIME traversal now have separate helpers. Existing tests retain their behavior assertions and check previously ignored fixture operations. Best-effort cleanup has explicit ignores with reasons. Two declaration-level exceptions preserve model-correctable tool errors and net/http's exact panic sentinel.

A new real SQLite regression reproduced an iteration error after one returned row: the old occurrence collector returned success. The collector now checks `Rows.Err`; the test verifies rollback of a preceding write. A malformed Firebase success response also returned success before its regression; success and failure JSON now decode explicitly, return retryable failures and log safe metadata. Response-write and streaming-deadline tests cover request error recording, unsupported deadline controls and failed deadline controls. SQL count/version reads and wrapped sentinel comparisons now preserve their error contracts. A reopened logging-test database closes correctly.

## Observed verification

- Go baseline `toolchain/run go go test -race ./...`: exit 0 before changes.
- Boundary regressions: row iteration and malformed Firebase success failed before their fixes. Final focused API/store/push race tests passed.
- `toolchain/go-quality-check`: exit 0; lint reports zero findings; module verification and source-symbol vulnerability scan passed. Reports under ignored `.local/quality/go/` include each exit, diagnostics and full scanner events.
- Checker tests cover lint findings, missing/malformed reports, stale lint reports, nonzero tool exits, timeouts, and vulnerability findings whose JSON scanner process returns zero. The checker gates reachable symbols rather than module/package-only notices.
- Real isolated positive controls: lint returned 1 for two unchecked calls. A temporary module using `x/net` 0.46.0 produced six reachable vulnerability IDs; the same report parser returned them. The controls removed the temporary module and changed no production dependency pins.
- `toolchain/check`: exit 0, including Go race/vet, formatting, quality, architecture and DOX, checker/hook/Worker tests and 334 Flutter tests.
- Release web build: exit 0.

All six compiled-web scenarios exited 0 on the first run: `toolchain/local-check`, `reminder-local-check`, `calendar-local-check`, `place-lookup-local-check`, `email-local-check` and `board-local-check`. They exercised previews/Confirm/Undo, offline recovery, reminder actions, day/week calendar navigation, approved lookup, source review/Retry/download/deletion and board moves against the changed Go server and real temporary SQLite databases. Fresh screenshots remain in ignored `.local/go-quality/browser-artifacts/`; tracked reference screenshots retain their previous contents.

The final review ran inline under the repository's no-subagent preference. It checked helper extraction order, transaction/lease checks, validation outputs, cleanup, exact panic identity, scanner JSON semantics and fixture failure assertions. No critical or important findings remain. This is author self-review, not independent review. The DOX pass updated server, API, push, store, tooling and evidence contracts; other owning docs keep their text because those package responsibilities and external contracts remain unchanged.

## Limits

These checks use synthetic local data and temporary databases. Vulnerability results reflect the database available at scan time; network or scanner failures fail the check. This work includes no production deployment, APK build or phone verification. Preserve the feature branch for owner review.
