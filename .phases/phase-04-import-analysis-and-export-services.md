# Phase 04 - Import Analysis And Export Services

## Objective

Create native services that connect local files to the analysis engine, support cancellation/progress, preserve imported source state for reanalysis, and export results.

## Scope

- Add native document/file selection services for audio files and ZIP archives.
- Add macOS folder import as a platform-specific convenience.
- Add ZIP extraction for imported archives.
- Add an async analysis coordinator that processes multiple files.
- Add progress state for importing, decoding, measuring, and analyzing.
- Add cancellation behavior.
- Cache enough source state to reanalyze after type or group overrides.
- Add CSV/text report export.
- Add gain-applied track export using final gain.
- Preserve source sample rate, channel layout, file type, and subtype where feasible.
- Add native save/share handoff for exported artifacts.

## Out Of Scope

- Final product UI polish.
- UI tests for full workflow.
- Changing analysis formulas.
- Removing reference app generated artifacts.

## Definition Of Done

- A user can import multiple audio files and receive a complete `AnalysisResult`.
- A user can import a ZIP archive of stems and receive a complete `AnalysisResult`.
- macOS users can import a folder of stems.
- Canceling analysis stops work and leaves the app in a recoverable state.
- Reanalysis after track/group overrides does not require selecting files again.
- CSV/text export includes the same core result data as the old frontend.
- Gain-applied export uses `10 ** (gain_db / 20)` and names files with signed one-decimal gain.
- Export behavior is available through platform-appropriate save/share UI.

## User-Testable Checks

- Import three or more audio files and verify results appear.
- Import a ZIP with the same files and verify comparable results.
- Change a track type, reanalyze, and verify recommendations update.
- Export adjusted tracks and verify filenames include gain values like `+2.5dB`.
- Reopen exported audio in a DAW or player and confirm files are valid.

## Validation

- Run `BuildProject`.
- Run service-level tests for file discovery, ZIP handling, cancellation, reanalysis state, and export naming.
- Run parity tests on a small fixture ZIP and loose-file set.

## Completion Notes

Status: Core services implemented

Implemented native import discovery for loose audio files, folders on macOS, and ZIP archives; async batch analysis with cancellation/progress; cached source state for override reanalysis; CSV/text report generation; and gain-applied audio export using `10 ** (gain_db / 20)` with signed one-decimal gain filenames.
Platform-specific limitations before Phase 05:

- Import/export UI handoff is service-ready but not yet wired into SwiftUI document pickers, share sheets, or macOS save panels.
- ZIP extraction supports standard local-file ZIP entries that are stored or deflated and rejects unsafe paths; ZIP entries that rely on data descriptors are reported as unsupported for now.
- Group/bus levels are estimated from analyzed track loudness until native bus render/measurement is added.

