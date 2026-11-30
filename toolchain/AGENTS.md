# Purpose

Pinned Podman runners, build helpers and verification scripts.

# Ownership

- `run`: Go and Flutter container runners and shared SDK caches.
- `check`: dependency/DOX checks, checker tests, hook tests, email Worker tests, Go checks and Flutter checks.
- `go-quality-check`: pinned Go lint, module integrity and reachable-vulnerability gates; local reports under `.local/quality/go/`.
- `flutter-quality-check`: selected Dart/DCL/Riverpod diagnostics, complexity, unused declarations and unused files; local reports under `.local/quality/`.
- `email-ingress-vectors.json`: synthetic cross-language HMAC fixture; no production addresses or secrets.
- `architecture-check`, `dox-check`, `tests/`: executable structure contracts and their regression tests.
- Local browser checks, model fixtures, real-model checks, callback probe and icon generation.

# Local Contracts

- Run commands from the repository root. `run go` starts in server/. `run flutter` starts in app/.
- Secrets come from process variables and never enter tracked files or browser processes.
- Named volumes cache dependencies, Android tools and the debug signing key. `minder-analysis-cache` and `minder-analysis-tool-cache` retain the analyzer and native-plugin caches across runner containers. Preserve them for installable APK updates.
- Flutter uses Java 17, at most two Gradle workers and cached NDK 28.2.13676358.
- `model_fixture.py` supplies the test OpenRouter endpoint on loopback port 8181 and plays the one agent through the real tool loop: it reads a source arrival or pasted text with `read_source` and then calls `propose_review`, finds and reads a source to answer a question, and inspects a review before it updates one candidate for a reply. `GET /requests` lists the steps it played. It fails the first reading of a `failure-report-check` email with HTTP 500. Never run it in production.
- `board-local-check` and `board-check.cjs` run the Board on compiled web against a temporary server and SQLite database: add a task, Start, Undo, Start, Done, Reopen, then Calendar, Board and Chat navigation. They assert the board API counts after each step, no chat entries, six owner audit rows and a stored task without a due date or completion time.
- The calendar browser scenario steps back by month until the fixture item's day (12 November 2026) shows, then checks selection, typed detail expansion/collapse, the week (the day column button opens the day), the day block (`Due 10:00, Call plumber`) opening its card in a sheet, Next day, a right mouse swipe back to the item's day, Month and the return to Chat. It saves `docs/evidence/local-calendar.png`, `-week.png` and `-day.png`.
- `email-check.cjs` reads items through `allItems`, which merges a fixed November 2026 window and a window around today, because fixture items use both kinds of date.
- The chat browser scenario checks delayed offline status without a message or Retry block, restored composer text after failed sends, and recovery/resend through the header icon.
- `serper_fixture.py` supplies a fake Serper on a temporary port and lists the requests it received (`<path> <query>`) at `GET /calls`. `place-lookup-local-check` and `place-lookup-check.cjs` run the offer card against compiled web, the model fixture and that fake: the card names the search, the offer runs none, Look it up runs exactly that `/maps` search and the preview shows the postal code, Skip runs none. Never run the fixtures in production.
- `model_fixture.py` joins text blocks into plain text, because requests mark prompt-cache breakpoints with `cache_control`.
- Chat, reminder, calendar and email local checks each start an isolated model fixture on a temporary port. Run browser scenarios in sequence.
- `email-local-check` and `email-check.cjs` cover signed ingestion, the one-at-a-time review (the opening message, `Appointment i of N` and the `Done` summary, with a three-appointment email that includes a Teams meeting), compiled-web answers/downloads/review, the appointment flow (question message, expanded structured email details, targeted inline duration reply, reminder chip, Confirm and separate saved phone/email/website/booking-reference fields) and real SQLite provenance and reminder schedules. Duration answers reach the model fixture before a preview appears; the fixture returns the chosen duration. The email scenario verifies model-written openings and a meeting link in persisted `details`. It blocks the event stream for the first Confirm and checks that the original preview resolves through history. The model fixture has local pause/resume controls for review replies so the browser can verify Working while the model call remains pending. The email scenario also fails the first reading of a four-item email and checks that a visible failure report becomes the newest chat message and that Retry recovers it. It pastes a long (over 4,000 characters) three-appointment text into chat, expects the same review, answers a source question during the review without changing any candidate, answers one candidate by quick reply (only it changes), and deletes the pasted source.
- Real-model checks use temporary databases and provider cost values. `real-model-multi-check.py [runs]` checks two proposals.
- `real-model-agent-check --preparation` runs `real-model-preparation-check.cjs`: a long synthetic email with three appointments, stated lengths and a required questionnaire must produce four candidates with timing options one day, two days and a week before the first visit. It checks forwarded and pasted reviews before choosing a time, walks review order before answering the questionnaire, then sends a custom three-days-before answer. It requires the task scheduled on that day, the original deadline retained, the other proposals unchanged, a valid Confirm, and the actual SQLite notification schedule on the chosen work day. Test-side matching inspects expected choice labels/dates; no production timing parser is added.
- `real-model-multi-check.py` expects the two moved appointments at the next Monday 10:00 and Sunday 13:00 in Amsterdam, computed from today, compared as instants; the agent may use `start_at` and clear `due_at`.
- `real-model-board-check [runs]` runs three independent chat scenarios per repetition against temporary servers: create/start/reopen an undated task, select one of three tasks by a partial title, and clarify two similar tasks before starting and completing the right one. It records provider costs and cached tokens. No debug traces are retained.
- `real-model-cache-check MODE GAP_SECONDS [MESSAGES]` measures single-call chat costs and cached tokens for `off`, `5m` and `1h`; a gap over five minutes checks expiration. A loopback relay prepends a unique synthetic system prefix per run so other runs cannot refresh its cache; authentication is forwarded only in memory and never logged.
- The preparation runner supplies a first appointment 21 days ahead in Amsterdam. The scenario derives all source dates, options and assertions from it, and the runner checks the final saved notification four days before that appointment.
- `android-board-check.py` uses a disposable emulator, a local-auth x64 debug APK and an empty temporary server database. It checks native keyboard add, moves and Undo, background/resume refresh, navigation and Undo dismissal; it saves `docs/evidence/native-board.png`. It rejects physical-device serials.
- `android-callback-check.py` uses a disposable emulator and rejects physical device serials.
- `export-orbits.py` exports canonical brand SVG geometry/lighting to Flutter data and inline guide/mockup artwork. Its --check mode rejects stale exports in toolchain/check.
- `render-icons.py` exports assets from brand/app-icon.svg (layers `minder-orbit`, `minder-mark`) and requires rsvg-convert: Android adaptive bitmap layers, monochrome vector, legacy and web PNGs, favicon, grant logo. Do not hand-edit generated icons.
- `flutter-quality-check` runs native analyzer diagnostics with fatal infos, DCL selected rules and cyclomatic complexity at 20, then unused-code and unused-file checks over `lib test` with `--monorepo` (Minder has no external library consumers). It analyzes private and public members. Each stage fails on tool errors; DCL also needs a fresh valid JSON report without lint or warning/alarm metrics. `.local/quality/summary.json` records stages and exits; `dcl.json` retains full metrics; per-stage logs retain diagnostics. Reports are ignored. Suppressions are declaration-level with the reason in source. No automatic fixes or deletes run.
- `go-quality-check` installs golangci-lint 2.15.0 and govulncheck 1.10.0 in the named Go cache using Go 1.27.4. It requires fresh valid lint and source-symbol vulnerability reports, propagates tool failures and timeouts, and gates reachable symbols (JSON scanner exits alone do not signal findings). Module/package-only advisories do not prove reachability. It checks module integrity, retains logs and a four-stage summary, and needs network access for initial tool installation and the vulnerability database. Runtime module pins stay in `server/go.mod`; tool dependencies stay outside that module.
- `architecture-check` reads Go package imports and Dart directives. Inner code cannot import infrastructure implementations.
- `dox-check` validates direct child indexes, source ownership, section order and local Markdown links.

# Work Guidance

Use standard-library Python and existing pinned tools. Keep checks reproducible and errors specific.
The owner authorized orbital preview APK builds and Telegram delivery. Preserve the cached signing key. Do not change emulator or hosted services during local checks.

# Verification

`toolchain/check` runs the complete local static/unit suite. Release web and the browser scenarios (chat, reminder, calendar, place lookup) verify rendered integration.
Structure checker regressions run with `python3 -B -m unittest discover -s toolchain/tests -v`.
The callback check and phone notification checks remain separate from Flutter unit tests.

# Child DOX Index

None.
