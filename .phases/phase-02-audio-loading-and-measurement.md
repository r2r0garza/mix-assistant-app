# Phase 02 - Audio Loading And Measurement

## Objective

Build the native audio measurement layer that can decode local files, prepare analysis buffers, and compute reference-equivalent measurements up to the point of gain recommendations.

## Scope

- Add an `AudioFileLoader` or equivalent service using `AVFoundation`.
- Read supported local audio URLs where Apple platform support allows.
- Preserve source metadata needed for later export: original URL, sample rate, channels, frame count, duration, file type, and format details where available.
- Convert decoded audio to normalized floating-point PCM.
- Downmix decoded audio to mono for analysis.
- Resample analysis buffers to 44.1 kHz.
- Implement RMS dBFS and peak dBFS.
- Implement active-frame selection with the reference parameters.
- Implement active RMS dBFS.
- Implement spectral analysis using `Accelerate`.
- Decide and document the LUFS implementation strategy.
- Implement integrated LUFS and active LUFS, or explicitly mark LUFS as the phase blocker if the strategy requires a separate spike.

## Out Of Scope

- Gain recommendations.
- Group/bus recommendations.
- Collision suggestions beyond producing raw spectra.
- Import UI.
- Exporting adjusted tracks.

## Definition Of Done

- The app can decode at least WAV and AIFF files locally.
- FLAC and MP3 support behavior is documented as guaranteed or best-effort by platform.
- The analysis buffer is mono at 44.1 kHz.
- RMS and peak measurements match the reference formulas on deterministic synthetic buffers; real-file Python parity is deferred to Phase 06.
- Active-frame selection matches the reference algorithm:
  - 50 ms hop.
  - 100 ms frame length.
  - nonsilent threshold above -80 dBFS.
  - top 30 percent by RMS.
  - reliable only with at least 3 selected frames and 0.4 seconds of active audio.
- LUFS availability and tolerance are documented.
- Measurement functions are independent of SwiftUI.

## User-Testable Checks

- Run synthetic-buffer measurement tests and confirm RMS, peak, active RMS, spectrum, and LUFS availability are produced.
- Confirm mostly silent synthetic buffers report low/unreliable active-region analysis.
- Confirm short synthetic buffers under 0.4 seconds report active LUFS as unavailable.

## Validation

- Run `BuildProject`.
- Run measurement unit tests.
- Defer real audio fixture comparison against the Python reference to Phase 06, when representative stems or generated fixtures are available.
- Record any future fixture notes in `.plan/analysis-parity-checklist.md` or a fixture-specific note file.

## Completion Notes

Status: Completed

Native audio loading and measurement services were added under `Domain/AudioMeasurement.swift` using `AVFoundation` for decode/resample and `Accelerate` for RMS, peak, and FFT spectrum work. The analysis buffer is mono 44.1 kHz floating-point PCM. WAV, AIFF, and AIF are treated as guaranteed Apple-platform formats; FLAC and MP3 are accepted as best-effort AVFoundation-supported formats.

LUFS decision: implement a native BS.1770-style path now, using K-weighting plus 400 ms gated integrated loudness, so the recommendation engine can depend on LUFS fields without a Python/runtime dependency. Fixture parity against `pyloudnorm` is deferred to Phase 06.

Current validation covers deterministic synthetic buffers for RMS, peak, true peak, active-frame selection, active-region reliability, spectrum shape, and LUFS availability. Real-stem/file parity is intentionally deferred to Phase 06.
