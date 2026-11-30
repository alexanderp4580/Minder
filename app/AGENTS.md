# Purpose

Flutter Android and web client.

# Ownership

Package/build configuration and the source, tests, native platform and asset folders.

# Local Contracts

Business validation runs on the server. The client displays typed results and errors.
The app has chat, a Kanban board of undated tasks and a calendar that views items and deletes them (with a confirm step). Preserve current API contracts, spacing and notification actions.
The current app uses Material icons; Carbon remains a design-guide difference.


The client uses url_launcher for user-tapped HTTPS, phone and email links on expanded calendar cards.

Flutter quality checks keep the standard Flutter lint baseline and enable strict type analysis, dynamic-call and discarded-future checks, selected DCL rules and Riverpod lint. Cyclomatic complexity over 20 fails the quality command; class method counts and UI Halstead scores are not blocking policies. Unused declarations and files are checked across production and test code. Exceptions must explain a specific platform or data contract at the declaration, never hide a directory or adopt an existing-violations baseline.

# Work Guidance

The runner starts in app/. Use format paths `lib test`. Orbital preview APK builds and delivery are authorized; preserve the cached signing key.

# Verification

From root: `toolchain/flutter-quality-check`, `toolchain/run flutter flutter test`, `toolchain/run flutter flutter analyze`,
`toolchain/run flutter dart format --set-exit-if-changed lib test`.
Release web and browser scenarios check client/server changes.

# Child DOX Index

- `lib/AGENTS.md`: source layers and composition
- `test/AGENTS.md`: controller, adapter and golden tests
- `android/AGENTS.md`: Android callbacks, notifications and launcher
- `web/AGENTS.md`: web bootstrap and generated icons
- `assets/AGENTS.md`: bundled fonts and licences
