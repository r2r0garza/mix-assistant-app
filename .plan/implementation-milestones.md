# Implementation Milestones

## Milestone 1: Replace Starter Data Model

Status: Not started

- Remove starter timestamp item flow from the app UI.
- Add native Mix Assistant domain types.
- Keep SwiftUI views compiling across macOS, iOS, and iPadOS.
- Add basic tests for enum/raw-value coverage.

## Milestone 2: Port Profiles And Recommendations

Status: Not started

- Port `profiles.py` constants into Swift.
- Port target range resolution, max boost lookup, raw/capped/final gain logic, and confidence.
- Add tests for representative tracks across neutral, rock, pop, metal, acoustic, ballad, and punk profiles.

## Milestone 3: Audio Measurement Spike

Status: Not started

- Decode WAV/AIFF/FLAC/MP3 where platform support allows.
- Downmix, resample, and measure RMS/peak.
- Decide LUFS implementation strategy.
- Create initial fixture comparisons with the Python reference.

## Milestone 4: Analysis Engine

Status: Not started

- Analyze multiple imported files asynchronously.
- Add filename-based type detection.
- Add active-frame mode, spectrum, collisions, groups, and override reanalysis.
- Return a single `AnalysisResult` value suitable for SwiftUI presentation.

## Milestone 5: Native Workspace UI

Status: Not started

- Build profile controls and file import.
- Show progress and cancellation.
- Show result summary, track gain table, group recommendations, and collision guidance.
- Support type/group overrides and reanalysis.

## Milestone 6: Export And Share

Status: Not started

- Export CSV/text analysis.
- Export gain-applied tracks.
- Present platform-appropriate save/share flows.

## Milestone 7: Cleanup And Commit Readiness

Status: Not started

- Decide how much of `.ReferenceApp` belongs in git.
- Remove generated artifacts only after explicit approval.
- Verify full Xcode build.
- Run native tests.

## Milestone 8: Persistent Library Storage

Status: Not started

- Create the macOS `~/.mix-assistant` store and platform-specific storage resolver.
- Add versioned JSON models for folders, sessions, and analysis snapshots.
- Load folders and sessions at startup to populate the sidebar.
- Persist folder/session create, rename, move, archive, and delete operations.
- Persist analysis snapshots after analysis and reanalysis.
- Add atomic-write, migration, and corrupt-file recovery tests using temporary storage roots.
