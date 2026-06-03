# Native Migration Roadmap

## Phase 1: Native Domain Model And Constants

- Replace starter `Item` model usage with Mix Assistant models.
- Add Swift enums for track type, group name, genre, mix intent, spectral band, confidence, and collision severity.
- Port profile constants from `profiles.py` exactly.
- Add value types for track metrics, target ranges, recommendations, groups, collisions, warnings, and analysis results.
- Add unit tests for profile resolution and target ranges.

## Phase 2: Audio Loading And Measurement

- Build an `AudioFileLoader` using `AVFoundation` that can read supported local URLs.
- Convert decoded audio to normalized floating-point PCM.
- Downmix to mono for analysis while preserving original source metadata for export.
- Resample analysis buffers to 44.1 kHz.
- Implement RMS dBFS, peak dBFS, active-frame selection, active RMS, and spectral analysis with `Accelerate`.
- Implement integrated LUFS. This is the highest-risk port because the Python reference uses `pyloudnorm`; add parity fixtures before relying on results.

## Phase 3: Recommendation Engine

- Port `recommendations.py`, `groups.py`, `collisions.py`, and `track_detection.py`.
- Keep functions pure where possible so they are easy to test.
- Preserve raw, capped, and final gain values separately.
- Preserve relationship adjustments such as backing vocals below lead, ambience below drum anchors, and guitar below lead vocal context.
- Add parity tests for gain caps, group balance, collision severity, and filename detection.

## Phase 4: Import, Analysis, And Export Services

- Add native file selection for audio files and ZIP archives.
- Add macOS folder import as a platform-specific convenience.
- Add an async analysis coordinator with cancellation and progress.
- Cache enough imported source state to support override reanalysis.
- Add gain-applied export that writes adjusted files and presents native share/save UI.

## Phase 5: SwiftUI Product UI

- Replace the starter UI with a native analysis workspace.
- Provide profile controls, import controls, analysis progress, results summary, track gain table, group view, collision view, and exports.
- Use platform-specific layout where it improves usability: split view for macOS/iPadOS, stacked navigation for iOS.
- Keep the UI dense, utilitarian, and focused on repeated mix-analysis work.

## Phase 6: Parity And Hardening

- Add audio fixtures covering quiet files, hot peaks, active-frame edge cases, unknown track names, and common stem groups.
- Compare Swift outputs against Python reference outputs within documented tolerances.
- Add UI tests for import, analyze, override, reanalyze, and export flows.
- Remove or ignore generated reference artifacts before committing if they are not intentionally preserved.

## Phase 12: Persistent Library Storage

- Create a durable local library store rooted at `~/.mix-assistant` on macOS.
- Use versioned JSON files for folder metadata, session metadata, and saved analysis snapshots.
- Read the store at startup and populate the sidebar before any new import is required.
- Persist folder/session creation, rename, move, archive, and deletion operations.
- Persist analysis and reanalysis snapshots, updating the owning session's latest analysis pointer.
- Use stable ids rather than folder/session names as primary keys.
- Use atomic writes and corruption recovery so a failed save does not destroy the user's library.
- Keep decoded PCM buffers out of the library store unless a later cache phase explicitly adds them.
- Keep iOS/iPadOS storage resolution separate because app uninstall removes the app container unless iCloud, external document storage, or another explicit persistence mechanism is added.

## Open Technical Questions

- Which LUFS implementation should the native app use: a first-party Swift port of BS.1770 gating, a small C/C++ library bridged into Swift, or a carefully tested custom implementation?
- Should MP3 support be guaranteed on all platforms, or treated as best-effort like the Python reference?
- Should iOS/iPadOS support ZIP export only, individual adjusted files through ShareLink, or both?
- Should analysis cache decoded PCM buffers, original file bookmarks, or both?
- When deleting a folder, should child sessions be deleted, archived, or moved into an unfiled section?
- Should iOS/iPadOS persistent library data use iCloud Drive, user-selected external documents, or app-container storage only?
