# Flutter quality checks

Verified locally on 2026-11-30, branch `flutter-quality`. The owner approved applying the audited recommendation and fixing its actionable findings. Release verification for the combined 0.16.1 build is recorded in [Go quality evidence](go-quality.md).

## Policy

`app/analysis_options.yaml` retains Flutter's lint baseline and adds strict casts, inference and raw-type checks, plus `avoid_dynamic_calls`, `discarded_futures` and `unawaited_futures`. These are the selected built-in safety rules from the VGA audit; the full style preset would add 2,055 findings, most about style or documentation.

Dart Code Linter 4.4.5 supplies eight selected rules, cyclomatic complexity with a limit of 20, unused declarations and unused files. Riverpod lint 3.2.0 runs through the native analyzer plugin. Pubspec and plugins pin both versions. The lockfile comparison against `main` found no version changes to existing dependencies.

`toolchain/flutter-quality-check` runs four stages and writes logs, DCL JSON and `summary.json` under `.local/quality/`. `toolchain/check` includes this gate before Flutter tests. Analyzer information-level findings fail the gate. DCL warning metrics also fail if the tool returns zero; missing or invalid metric reports and tool errors fail. The command removes stale DCL reports before starting. Reports and analyzer caches stay outside Git.

The existing architecture checker owns layer boundaries. Its regression tests cover direct package and relative imports, Flutter in domain, `dart:io`, conditional URIs, re-exports and valid domain/controller imports. The earlier DCL banned-import trial missed conditional imports and exports, so this integration keeps the existing checker.

## Fixes and exceptions

Typed nested JSON projections replace dynamic calls. Small decoding helpers preserve absent-value defaults, legacy question strings, unknown-state skipping and invalid-data errors. Preview row formatting now has its own module; focused helpers handle field visibility, labels, values and legacy note promotion. Chat follow-up callbacks and capture status text have named functions. Calendar labels and date-end handling avoid nested conditionals.

| Reviewed function | Audited complexity | Final complexity |
| --- | ---: | ---: |
| `itemFromJson` | 26 | 8 |
| `captureFromJson` | 30 | 6 |
| `previewRows` | 29 | 4 |
| `CaptureView._content` | 21 | 17 |
| `ChatScreen.build` | 21 | 13 |

Removed unused `CalendarTokens.dayHeight`, `CalendarTokens.selectionSize` and the private calendar cell's unused context argument. Intentional asynchronous calls use `unawaited`; JSON test fixtures declare their types.

Exceptions sit on individual declarations with reasons:

- Web attachment functions: conditional platform exports make DCL report false unused-code findings.
- Redirect stub argument: retain the platform function signature.
- `Capture.subject`, `CaptureAttachment.size`, `CaptureCandidate.changeId`: retain wire metadata for source review and future use.
- Standalone native auth probe: it does not use Riverpod and needs no ProviderScope.

The selected DCL trial also flagged valid capability checks between `ChatRepository` and `CaptureRepository` as unrelated assertions, although `ChatApi` implements both. The configuration omits that unreliable rule. There is no baseline file or directory-wide suppression of findings.

## Verification

- Baseline `toolchain/check`: exit 0, 330 Flutter tests.
- Before refactoring, new wire boundary cases and existing preview/item checks: 23 passed.
- Final `toolchain/check`: exit 0, 334 Flutter tests, Python checker tests, hook tests, email worker tests, Go race tests and vet, architecture, DOX, formatting and all four quality stages.
- Release web build: exit 0. Flutter widget goldens remain unchanged.
- All six compiled-web scenarios exited 0: board, calendar, reminder, place lookup, email and chat. Each ran against a disposable local Go/SQLite fixture. Chat covered phone and desktop layouts, offline recovery, confirm/discard/complete/Undo and persisted writes. Generated screenshots stay in `.local/flutter-quality/browser-screenshots/`; committed release screenshots stay unchanged.
- Inline review checked parsing defaults, candidate-state ordering, preview field order, chat lifecycle callbacks, gate failures, exceptions and dependency versions.

Actual tool controls used a temporary domain file and removed it after each run:

| Seeded fault | Observed result |
| --- | --- |
| Information-level dynamic call, with no compile error | Analyzer exit 1, `AVOID_DYNAMIC_CALLS` |
| Function with cyclomatic complexity 23 | DCL exit 2; JSON identifies the function and metric |
| Unused declaration | Unused-code exit 1 |
| Unused file | Unused-files exit 1 |

The clean gate then passed all four stages. Python regression tests also prove that a failed stage stops execution, a missing DCL report fails, and a warning metric fails despite a zero process status.

Local run logs and control results: `.local/flutter-quality/`; quality reports: `.local/quality/`. These files are ignored. No real-model calls, emulator or physical-phone checks were needed for this tooling slice.
