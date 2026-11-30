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

These checks use synthetic local data and temporary databases. Vulnerability results reflect the database available at scan time; network or scanner failures fail the check. The local checks do not verify physical-phone behavior. Release results follow below.


## Release 0.16.1+48

The owner authorized merging all work, deployment, a new APK and removal of old branches. `main` fast-forwarded through Flutter quality, Go quality and release commit `fd27ac2`. The merged release passed a fresh `toolchain/check` with exit 0 and 334 Flutter tests.

The release APK build exited 0. `aapt` reports package `io.liveleds.minder`, version 0.16.1, code 2048 and arm64 only. `apksigner verify` passed; the certificate SHA-256 matches 0.16.0 (`7bbc3aba5e417ffe87efa00c53c183c6490dc61905ce7231aaf99f87666d2572`). Binary inspection found the production API address and none of the tested emulator API addresses.

Artifact: `.local/artifacts/Minder-0.16.1-arm64.apk`, 19,753,266 bytes, SHA-256 `e41a1701bb1058b003afdc4d3b65b781d0e902204475b3cbabdbd67d6bb6aedc`. Telegram confirmed delivery as message 2249 with the matching size. The session workspace also contains a copy.

Coolify deployment `ku0fgbut8xqf5nnd1nkto0su` finished at commit `fd27ac2e91e05bb7fa1f85887ab4014cc341ed14`. Application read-back reports `running:healthy` and the same commit on `main`. The previous verified runtime `2f6a00d` remains the rollback pin. Unauthenticated external `/v1/health` receives 401 through Access; no authenticated production behavior scenario or physical-phone check was run.

`flutter-quality` and `go-quality` were deleted after merging. Origin and the local repository retain only `main`. Detached worktrees and the archived board stash remain intact. Release documentation commits may follow the pinned runtime commit without changing the deployed application source.
