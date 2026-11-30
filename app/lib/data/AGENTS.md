# Purpose

Client infrastructure adapters.

# Ownership

HTTP/SSE client, JSON mapping, OAuth and Android notification channel.

# Local Contracts

Implement domain interfaces. Keep routes, wire keys, native method names and serialization here.
ProviderScope owns shared API/auth clients. Channel callbacks detach when their controller disposes.
Do not embed server secrets in the client. Public Firebase identifiers are runtime data.

Capture routes use owner authentication. A review answer returns the owner's own entry. Attachment bytes download through the shared authenticated client; web Blob and Android FileProvider adapters save/open them without public URLs.


`UrlLinkLauncher` uses url_launcher in external-application mode. It rejects schemes outside HTTPS, tel and mailto, empty targets, hostless URLs and URLs with user information. Platform failures return false. `wire.dart` retains item notes, kind, reminder offsets and optional remind_at.


Item JSON preserves `phone`, `email`, `website` and `booking_reference`; `details` maps label/value pairs into typed values; absent keys keep older responses compatible.

Capture JSON retains the full candidate proposal as read-only detail fields; original evidence and subjects remain available in the source data. `wire.dart` casts nested JSON objects before field access and shares optional scalar defaults. Unknown candidate states are skipped before reading their proposal. Missing arrays remain empty; malformed nested objects fail instead of disappearing silently.

`entryFromJson` reads the optional `options` list; an absent list is empty.

Wire spellings become domain enums through `fromWire`. Unknown values fall back so one new value cannot fail a whole load: item status → open, capture status → ready for review, change state → failed, other kinds and actions → null; candidates in an unknown or superseded state are left out. A closed reminder firing reads as handled unless it is superseded or cancelled.

`BoardApi` implements `BoardRepository` over the shared `ChatApi.request` function: `GET /v1/board`, `POST /v1/items` (title) and `POST /v1/items/{id}/status` (expected version and status); the optional `completed_at` restores Done ordering on Undo. `POST /v1/items/{id}/edit` sends the expected version and changed title, notes or priority. Delete goes through the injected `ItemDeletion`. `api_request.dart` owns the shared request function type. A 409 sets `RepositoryFailure.conflict`. `boardFromJson` tolerates a missing column.

# Work Guidance

Keep responsibilities focused. Preserve existing widget appearance during refactors.

# Verification

From root: `toolchain/run flutter flutter test`, `toolchain/run flutter flutter analyze`, `toolchain/architecture-check`.

# Child DOX Index

None.
