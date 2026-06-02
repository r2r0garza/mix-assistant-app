# Phase 05 - SwiftUI Product UI

## Objective

Replace the starter interface with the first complete native Mix Assistant workspace.

## Scope

- Build profile controls for genre, mix intent, and active-frame mode.
- Build import controls for audio files and ZIP archives.
- Add macOS folder import control.
- Show analysis progress and cancellation.
- Show result summary: track count, group count, average gain, profile, active/full mode, and timestamp.
- Show track gain table with metrics, warnings, confidence, type override, group override, and reanalysis action.
- Show group recommendations and internal-balance status.
- Show collision guidance and band energy context.
- Add export actions for CSV/text and gain-applied tracks.
- Use platform-appropriate layout:
  - macOS and iPadOS: split or multi-column workspace where useful.
  - iOS: compact stacked navigation.

## Out Of Scope

- New analysis behavior.
- Advanced visualizations beyond useful result review.
- Marketing or landing-page UI.
- Full UI test suite, unless a narrow test is needed to verify navigation.

## Definition Of Done

- The first screen is the usable Mix Assistant workspace, not a placeholder or marketing page.
- A user can complete the core workflow from UI: choose profile, import files, run analysis, review results, override type/group, reanalyze, and export.
- The UI compiles and runs on macOS, iOS, and iPadOS.
- Text does not overlap or truncate badly in common desktop, iPad, and iPhone widths.
- Controls use native SwiftUI patterns and platform conventions.
- The UI remains work-focused and dense enough for repeated mix-analysis use.

## User-Testable Checks

- Launch the app and complete a full analysis without touching developer tools.
- On macOS, verify folder import is visible and usable.
- On iPhone-sized layout, verify the workflow remains reachable without overlapping text.
- Change overrides in the track table and verify reanalysis updates visible values.
- Export from the UI and verify save/share behavior appears.

## Validation

- Run `BuildProject`.
- Render or run previews for key views where useful.
- Run at least one manual pass on macOS and one iOS/iPadOS destination if available.
- Add UI tests for the highest-risk navigation or workflow if practical in this phase.

## Completion Notes

Status: Initial native workspace implemented

- Replaced the starter SwiftUI form with a usable Mix Assistant workspace.
- Added profile controls, audio/ZIP import, macOS folder import, progress, cancellation, result summary, track override/reanalysis controls, groups, collisions, report export, and gain-applied track export.
- Validated with `BuildProject` on June 2, 2026.

Unresolved UI compromises before Phase 06:

- Manual macOS, iPadOS, and iPhone layout passes are still needed with real audio stems.
- Gain-applied export currently uses a folder picker on all platforms; revisit in Phase 06 if iOS share-sheet packaging is preferred.
