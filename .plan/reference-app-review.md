# Reference App Review

## Backend Responsibilities

The backend is a FastAPI wrapper around a mostly pure domain layer. For the native app, the API and upload service are disposable, but the domain behavior should be ported.

Important backend files:

- `.ReferenceApp/backend/app/domain/audio.py`: loading, resampling to 44.1 kHz mono, RMS, peak, true peak, transient peak, integrated LUFS, active-region selection, and spectral analysis.
- `.ReferenceApp/backend/app/domain/analysis.py`: single-track analysis orchestration and warning generation.
- `.ReferenceApp/backend/app/domain/profiles.py`: instrument targets, group targets, genre offsets, mix-intent offsets, boost caps, relationship priorities, and thresholds.
- `.ReferenceApp/backend/app/domain/recommendations.py`: LUFS-based gain recommendation, peak cap, profile boost cap, confidence, and cross-track relationship adjustments.
- `.ReferenceApp/backend/app/domain/groups.py`: group membership, adjusted bus summing, group LUFS/RMS fallback, bus gain recommendation, and internal-balance checks.
- `.ReferenceApp/backend/app/domain/collisions.py`: competing instrument pairs, spectral-band collision scoring, severity thresholds, and suggestions.
- `.ReferenceApp/backend/app/domain/bands.py`: spectral band definitions and collision frequency calculation.
- `.ReferenceApp/backend/app/domain/track_detection.py`: filename-driven track type detection.
- `.ReferenceApp/backend/app/services/export_service.py`: applying final gain to original audio and writing adjusted tracks.

## Analysis Pipeline

1. Discover supported files: `.wav`, `.aiff`, `.aif`, `.flac`, optional `.mp3`.
2. Load each file as mono at `TARGET_SR = 44100`.
3. Detect track type from filename.
4. Measure full RMS, active RMS, peak, true peak when possible, transient proxy, full integrated LUFS, active LUFS, and spectrum.
5. Generate warnings for unknown type, unreliable active region, invalid transient, large RMS/LUFS delta, and hot peak.
6. Recommend raw gain from LUFS target midpoint.
7. Cap positive gain by peak headroom.
8. Cap positive gain by profile max boost.
9. Finalize cross-track relationship constraints.
10. Compute collisions and group/bus recommendations.
11. Serialize result data for tables, charts, exports, and reanalysis after overrides.

## Frontend Workflow

The old frontend supports:

- Selecting genre and mix intent before analysis.
- Selecting either one ZIP archive or multiple audio files.
- Chunked upload progress and cancellation.
- Active-frame mode toggle.
- Results summary with track count, group count, and average gain.
- Track table with type and group overrides.
- Reanalysis after changing overrides.
- Group summary and collision grid.
- CSV, text report, print, and gain-applied ZIP export.

For native UI, keep the workflow concepts but redesign around platform conventions: document import, split views on macOS/iPadOS, compact navigation on iOS, native tables/lists, local progress, and native export/share flows.

## Native Migration Notes

- The web API upload lifecycle should become local file access and async analysis tasks.
- Reanalysis should reuse loaded/imported sources or cached analysis input, not re-read through a server.
- ZIP handling is still relevant for import/export, but it belongs in a native file service.
- Folder-path analysis is macOS-only unless implemented through document picker semantics.
- Gain-applied export must preserve source sample rate, channel shape, and format/subtype where possible.
