# Minder

Personal task assistant for Android and web. Flutter provides chat and a calendar. Go and SQLite store items and chat history.

The app supports item and profile previews, Confirm, Discard, Undo, lists, recurrence, reminders and calendar queries. Cloudflare Access protects the deployed app.
The assistant uses Claude Haiku 5.5 through OpenRouter. Its key stays on the server.

## Local work

Podman runners pin Go 1.27.4 and Flutter 3.47.6. No host SDK is needed.

```sh
toolchain/check
toolchain/run flutter flutter build web --release --no-wasm-dry-run
```

`toolchain/check` enforces Go package boundaries, Flutter layers and the Agent0ai DOX tree, then runs the local suites.

`toolchain/flutter-quality-check` runs the selected Dart safety rules, DCL 4.4.5 and Riverpod lint 3.2.0. It fails on configured diagnostics, cyclomatic complexity over 20, unused declarations or unused files. Full metrics and stage results are in ignored `.local/quality/` reports. `toolchain/check` includes this command and the architecture checker, which also guards exports and conditional imports. Exceptions identify specific platform/data contracts in source; no existing-violations baseline is accepted. See [quality evidence](docs/evidence/flutter-quality.md) for fixes and gate controls.

`toolchain/go-quality-check` runs golangci-lint 2.15.0, `go mod verify` and govulncheck 1.10.0 through Go 1.27.4. It gates production complexity over 20, correctness diagnostics in source and tests, and reachable vulnerable symbols. Initial runs install pinned tools in the named Go cache; vulnerability checks need the Go vulnerability database. Reports and exits stay under ignored `.local/quality/go/`. Tool errors and invalid or missing reports fail the command. `toolchain/check` includes it.

Run the server with `ENV=development AUTH_MODE=dev`. Use `ENV=test AUTH_MODE=dev` for test fixtures. Production requires authentication.
Set `DATABASE_PATH`, `WEB_DIR` and `LISTEN_ADDR` to the local database, web build and listener.
Provide `OPENROUTER_API_KEY` through the environment. `MONTHLY_LIMIT_EUR` defaults to 5; `USD_TO_EUR` defaults to 1.
Set `SERPER_API_KEY` to turn on the place lookup; without it chat offers none. `SERPER_URL` may override the endpoint outside production only. The lookup sends the offered query text to Serper after the owner taps Look it up.
Production requires `CF_ISSUER`, `CF_AUDIENCE` and `OWNER_EMAIL`.
Set them in the deployment environment before starting this build. The server has no identity defaults.
`CF_ISSUER` must be an HTTPS origin. Unknown `ENV` values fail startup.
Budget and conversion settings must be finite positive numbers.
Set `LOG_LEVEL` (debug, info, warn, error; default info) and `LOG_FORMAT` (text or json; default text). The server logs requests, state changes, model calls, push attempts and reminder events. Debug adds transactions and worker ticks. Ordinary logs exclude secrets, tokens and message text. Owner-approved temporary sensitive capture requires both `AGENT_TRACE_DIR` (an absolute private directory outside served roots) and `AGENT_TRACE_UNTIL` (an RFC3339 deadline). It includes whole original emails, parsed documents and model exchanges. Capture stops at expiry; existing private files remain for inspection and cleanup. See [logging](docs/logging.md#temporary-private-agent-traces).
`PROMPT_CACHE` accepts `off` (default), `5m` or `1h`. Caching saves on closely spaced turns; isolated writes cost more. The owner can opt into a TTL when usage justifies it.
The meter reserves €0.02 times the conversion rate before each call. Unknown provider costs keep that reservation.

For controlled browser checks, run `python3 toolchain/model_fixture.py`, then `toolchain/local-check`.
The fixture listens on loopback port 8181. It never runs in production.
`local-check` starts a temporary SQLite-backed server and drives the compiled Flutter web app with Playwright.

Build an installable arm64 APK:

```sh
toolchain/run flutter flutter build apk --release --target-platform android-arm64 --split-per-abi
```

The build uses the debug signing key. Phone approval gates merging to `main`.

Requirements: [docs/requirements.md](docs/requirements.md).
Scope: [docs/m0-spec.md](docs/m0-spec.md).
Execution: [docs/m0-execution.md](docs/m0-execution.md).
Evidence: [docs/evidence/m0.md](docs/evidence/m0.md).
Architecture: [docs/architecture.md](docs/architecture.md).
Architecture checks: [docs/evidence/architecture-cleanup.md](docs/evidence/architecture-cleanup.md).
Brand: [brand/index.html](brand/index.html).

## Forwarded email capture

Email capture is opt-in. It uses direct Cloudflare Worker delivery, a private source directory and the existing model budget.
Configure the environment privately and follow [email capture operations](docs/email-capture-operations.md).
Personal sender values belong only in deployment environment/secrets; they are absent from this repository's examples.
