# Board cleanup release

Verified on 30 November 2026 for app 0.16.0+47. The owner requested the APK and all work merged into clean `main`. Work ran inline.

## Local checks

- `toolchain/check`: exit 0; 330 Flutter tests, Go race tests and vet, formatting, architecture, DOX, checker, hook and email Worker tests.
- Focused edit-dialog regression: the unchanged-Save assertion failed before the fix; the 25-test board screen suite passed afterwards. Save now requires a changed field, and changing only notes enables it.
- Release web build: exit 0. Board, Calendar, reminder, place lookup, email and chat browser scenarios passed against temporary servers and SQLite. The first reminder attempt timed out waiting for its button during concurrent Android builds; a rerun passed. The final Board scenario also passed after the dialog fix.
- Restored files were reviewed against current main; current calendar pager, duration, typed enum and empty-day behavior remain covered by the suite. Stale conflict index entries are resolved by staging the reviewed tree.

## Real model

All calls used TokenCrypt credentials, synthetic sources and temporary local databases.

| Check | Result |
|---|---|
| `real-model-board-check 3` | 9/9 scenarios, $0.0101 recorded cost |
| `real-model-multi-check.py 3` | 3/3 runs |
| `real-model-agent-check --preparation` | 3/3 runs; $0.0128, $0.0107 and $0.0097 |

Preparation covers forwarded and pasted email, three appointments and one preparation task, separate work date and deadline, one effective notification, confirmation and a correction through ordinary chat. Fixed November/December fixture dates had expired; the runner now supplies an appointment 21 days ahead and derives all assertions from it.

[BRD-04](../tickets/BRD-04.md) records isolated cache measurements. A unique synthetic system prefix prevents other model runs refreshing a measurement. Uncached turns cost about $0.0018; five-minute cache writes about $0.0022, with no hits after 330 seconds. Closely spaced turns hit the cache. Default `PROMPT_CACHE=off`; validated `5m` and `1h` remain available. A shared-prefix experiment was excluded because other checks kept it warm.

## Android

A disposable Android 15 x64 emulator with KVM ran a local-auth debug build against a throwaway database. Native keyboard add, Start, Undo, Done, Reopen, a background mutation followed by resume refresh, Calendar/Board navigation and Undo dismissal passed. `toolchain/android-board-check.py` passed again on the final debug build and preserves the check; it rejects physical-device serials. Its first fresh-start attempt read an old accessibility dump; the check now removes the old dump, waits for a current tree and verifies keyboard focus and typed text before Enter. The release APK uses the production address; the test APK uses the loopback server.

The owner has not reviewed this release on a physical phone. Emulator evidence does not establish physical-phone notification delivery.

## Source preservation

The original older `guided-email-review` working edits were preserved in a named Git stash before cleaning that worktree; `.local/archive/board-cleanup-original-stash.txt` records its object ID. The earlier archived patch and untracked files remain in `.local/archive/board-cleanup-2026-11-16`. The completed version is the board cleanup release.

DOX pass: owning client, server, toolchain and ticket contracts were updated. Root ownership and the other child indexes remain valid; root `AGENTS.md` was left unchanged because this slice changes no global policy. Screens and the board mockup agree.

Ticket outcomes: 17 Done, BRD-17 Won't fix. See the [ticket index](../tickets/AGENTS.md).

## Release artifact

`flutter build apk --release --target-platform android-arm64 --split-per-abi` exited 0 on the final code. The first final-build process was interrupted before it produced an APK; the standalone rerun built successfully. Artifact: `.local/artifacts/Minder-0.16.0-arm64.apk`, 19,751,954 bytes, SHA-256 `d338f2b74df25ad4bcabdb88740be44f4e7aa1702f673970b6ca7a63c0183986`. `aapt` reports `io.liveleds.minder`, version 0.16.0, code 2047. `apksigner verify --print-certs` passes with the same certificate SHA-256 as 0.15.2: `7bbc3aba5e417ffe87efa00c53c183c6490dc61905ce7231aaf99f87666d2572`. ZIP inspection confirms arm64-only native libraries and the production API URL, without the local emulator URL.

The final server with default caching disabled also passed the three board scenarios (3/3, $0.0130) and preparation (1/1, nine calls, $0.0247).

The final APK was delivered through the existing Telegram bot and chat: message 2248, accepted document size 19,751,954 bytes. The workspace copy has the same SHA-256. Source `2f6a00d` was fast-forwarded into `main`, the full local suite passed again on `main`, and the commit was pushed. The merged `board-cleanup` and `guided-email-review` branches were deleted.

## Deployment

Coolify deployment `nfvvjgmvxwu8yvqaraup3qjd` finished on `2f6a00d2bf961f0fe50ac9a2dbac7b7f38586d4e`. Application read-back reports `running:healthy`, branch `main` and that same commit. The Docker health check calls `/v1/health`. Production has no `PROMPT_CACHE` override, so this release uses the measured `off` default. No schema change; rollback pin `22f928f`.
