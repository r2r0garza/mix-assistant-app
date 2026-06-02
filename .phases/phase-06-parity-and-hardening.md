# Phase 06 - Parity And Hardening

## Objective

Prove the native app preserves the reference app's important behavior and harden common failure cases.

## Scope

- Add deterministic audio fixtures:
  - quiet file.
  - hot peak file.
  - short file under 0.4 seconds.
  - sparse active-region file.
  - known kick/bass/vocal/guitar stem set.
  - unknown filename.
- Generate or capture Python reference outputs for those fixtures.
- Compare Swift analysis outputs against the reference within documented tolerances.
- Add tests for errors and skipped files.
- Add UI tests for import, analyze, override, reanalyze, and export flows.
- Improve user-facing errors for unsupported files, unreadable files, empty ZIPs, failed export, and cancellation.
- Profile performance and memory on representative file sets.

## Out Of Scope

- Major new features.
- Redesigning the UI.
- Changing recommendation formulas except to fix parity errors.
- Git cleanup unless needed for test fixtures.

## Definition Of Done

- Fixture parity tests pass or each exception has a documented reason and tolerance.
- Unsupported and invalid inputs produce clear recoverable errors.
- Cancellation is reliable during long analysis.
- Export failures do not corrupt app state.
- UI tests cover the core happy path.
- Performance is acceptable on a representative multitrack set, or bottlenecks are documented with next actions.

## User-Testable Checks

- Run the same fixture set through Python reference and native app and compare visible result values.
- Try an unsupported file and verify the app reports the issue without crashing.
- Cancel a larger analysis and immediately start a new one.
- Run a full analysis/export workflow on macOS and at least one mobile platform target.

## Validation

- Run `BuildProject`.
- Run all native unit tests.
- Run UI tests.
- Run fixture parity comparisons.
- Record final tolerances for LUFS, RMS, peak, gain, group level, and collision scores.

## Completion Notes

Status: In progress

Completed native hardening slice:

- Added synthetic fixture coverage for quiet, hot-peak, short, and sparse active-region measurement behavior.
- Added clear localized errors for unsupported formats, unreadable audio, conversion failures, empty audio, unsafe ZIP entries, unsupported ZIP entries, ZIP extraction failures, and empty/no-audio selections.
- Added tests for unsupported selections, empty ZIPs, corrupt audio file errors, cancellation, and export failure behavior.
- Gain-applied export now writes through a temporary file before replacing the destination, so failed exports do not overwrite existing output.

Current native validation:

- `BuildProject` passes.
- `RunAllTests` passes: 37/37 tests.

Remaining before Phase 07:

- Generate or capture Python reference outputs for real WAV/AIFF fixture files.
- Record final tolerances for LUFS, RMS, peak, true peak, gain, group level, and collision scores.
- Replace placeholder UI launch tests with import/analyze/override/reanalyze/export workflow coverage.
- Profile performance and memory on a representative multitrack set.
