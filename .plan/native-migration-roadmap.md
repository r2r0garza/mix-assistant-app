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

## Open Technical Questions

- Which LUFS implementation should the native app use: a first-party Swift port of BS.1770 gating, a small C/C++ library bridged into Swift, or a carefully tested custom implementation?
- Should MP3 support be guaranteed on all platforms, or treated as best-effort like the Python reference?
- Should iOS/iPadOS support ZIP export only, individual adjusted files through ShareLink, or both?
- Should analysis cache decoded PCM buffers, original file bookmarks, or both?
