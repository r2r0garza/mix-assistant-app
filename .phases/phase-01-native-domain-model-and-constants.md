# Phase 01 - Native Domain Model And Constants

## Objective

Replace the starter app's generic model assumptions with native Mix Assistant domain types and exact profile constants from the Python reference.

## Scope

- Add Swift enums for track type, group name, genre, mix intent, spectral band, confidence, and collision severity.
- Add Swift value types for target ranges, source metadata, track metrics, gain recommendations, group results, collision results, file errors, and analysis results.
- Port constants from `ReferenceApp/backend/app/domain/profiles.py`, `groups.py`, and `bands.py`.
- Add pure helpers for profile resolution, target lookup, boost-limit lookup, group membership, and band labels.
- Add unit tests for enum coverage, profile resolution, target offsets, group mapping, and spectral band ranges.
- Replace starter SwiftData `Item` usage only if needed to keep the app shell coherent.

## Out Of Scope

- Audio decoding or measurement.
- LUFS implementation.
- Gain recommendation logic beyond target/limit lookup.
- File import, export, or real analysis.
- Full product UI.

## Definition Of Done

- The app builds on the active Xcode scheme.
- No screen presents the starter timestamp item workflow as the future app direction.
- All native constants needed by later phases exist in Swift and are testable without audio files.
- A user or developer can inspect tests and see that representative neutral, rock, pop, metal, acoustic, ballad, and punk profiles resolve correctly.
- Track type and group name lists match the reference app.
- Spectral bands match the reference frequency ranges:
  - sub: 20-80 Hz
  - low: 80-250 Hz
  - low_mid: 250-800 Hz
  - mid: 800-2500 Hz
  - upper_mid: 2500-6000 Hz
  - hi: 6000-16000 Hz
  - air: 16000-20000 Hz

## User-Testable Checks

- Launch the app and confirm the starter add/delete timestamp UI is gone or clearly replaced by a Mix Assistant placeholder.
- Confirm profile options include `neutral`, `acoustic`, `ballad`, `metal`, `pop`, `punk`, and `rock`.
- Confirm mix intents include `neutral`, `aggressive`, `natural`, and `vocal_forward`.

## Validation

- Run `BuildProject`.
- Run native unit tests for domain constants/profile resolution.
- Use `XcodeRefreshCodeIssuesInFile` on changed Swift files if compiler diagnostics are needed before a full build.

## Completion Notes

Status: Implemented

- Native domain enums, value types, profile constants, group mappings, and spectral band ranges were added under `mix-assistant-app/Domain/`.
- Reference constants were ported from `profiles.py`, `groups.py`, and `bands.py` with no intentional deviations.
- The starter timestamp item workflow was removed and replaced with a Mix Assistant profile/target placeholder.
- `ReferenceApp` was removed from Xcode project membership without deleting files so generated `.venv` and `node_modules` content is not bundled into the native app.
- Validation: macOS app build succeeded. Unit test target build-for-testing succeeded; test execution is blocked in this sandbox by `testmanagerd` access restrictions.
