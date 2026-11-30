# BRD-13: Muddled seams and file cohesion

Kind: Code quality. Severity: Low. Status: Done.

## Problem

BoardApi imports chat_api.dart for a typedef; ChatApi exposes a private method as `request`; helpers used by Confirm and attributes live in command/board.go.

## Evidence

Code reading.

## Fix

Move `ApiRequest` to its own file; split command helpers into files named for what they do.

## Verification

`toolchain/check` exited 0 on 30 November 2026, including architecture checks. `ApiRequest`, shared item writes and placement preview fields have separate owning files.
