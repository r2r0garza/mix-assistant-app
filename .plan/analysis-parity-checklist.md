# Analysis Parity Checklist

## Audio Measurement

- `TARGET_SR` is 44100 Hz for analysis.
- Analysis input is mono.
- RMS dBFS uses `20 * log10(max(rms, 1e-9))`.
- Peak dBFS uses `20 * log10(max(max(abs(samples)), 1e-9))`.
- True peak is preferred for safety capping when available; peak is the fallback.
- Active-frame selection uses 50 ms hop, 100 ms frame length, nonsilent threshold above -80 dBFS, and top 30 percent by RMS.
- Active-region reliability requires at least 3 selected frames and at least 0.4 seconds of active audio.
- Active LUFS returns unavailable when active audio is shorter than 0.4 seconds.
- Spectral analysis uses long-term spectrum or active-frame spectrum depending on mode.
- Native phase-2 measurement tests currently use deterministic synthetic buffers; WAV/AIFF fixture parity runs against the Python reference are deferred to Phase 06.
- Native LUFS uses a BS.1770-style implementation with K-weighting and gated 400 ms blocks; compare against `pyloudnorm` during Phase 06 before using it for final recommendation parity.

## Gain Recommendations

- Raw gain equals target LUFS midpoint minus measured LUFS.
- Positive gain is capped by peak headroom.
- Positive gain is capped by profile max boost.
- LUFS unavailable forces final recommendation to 0 dB with a warning.
- Preserve raw, capped, final, and `rec_gain` values.

## Profiles

- Genres: `neutral`, `acoustic`, `ballad`, `metal`, `pop`, `punk`, `rock`.
- Mix intents: `neutral`, `aggressive`, `natural`, `vocal_forward`.
- Track targets, group targets, offsets, max boost limits, relationship priorities, warning thresholds, and confidence modifiers match `profiles.py`.

## Track Relationships

- Backing vocals stay below lead vocal.
- Overhead, room, and hi-hat stay below kick/snare anchors.
- Guitar and lead guitar stay below lead vocal context.
- Confidence recalculates after relationship warnings.
- Expanded taxonomy warnings are native additions beyond the original Python reference:
  snare bottom support/phase balance, drum sample reinforcement, sparse cymbal accents,
  bass DI/amp layering, bass synth low-end risk, guitar DI/reamp double-counting,
  lead guitar/vocal masking, orchestral support masking, low strings/brass/woodwind
  conflicts, conservative harp/orchestral percussion treatment, and ambiguous bass
  classification confidence reduction.
- Representative phase 11 unit coverage records raw/capped/final gain stability through
  the existing recommendation tests and verifies family/source/role metadata from the
  expanded taxonomy tests.

## Groups

- Groups match `GROUP_TYPES` in `groups.py`.
- Group buses are summed from member waveforms after track gain is applied.
- Group level uses active LUFS with active RMS fallback.
- Positive bus gain is capped by bus peak ceiling and group max boost.
- Bus gain is approved only when internal balance passes.

## Collisions

- Competing pairs match `COMPETING_PAIRS`.
- Bands are `sub`, `low`, `low_mid`, `mid`, `upper_mid`, `hi`, `air`.
- Collision score uses band-energy product between averaged spectra by type.
- Low-end collision modifier affects severity normalization.
- Suggestions should match reference strings unless intentionally rewritten.

## Export

- Gain-applied export uses final gain.
- Linear gain conversion is `10 ** (gain_db / 20)`.
- Output filename includes signed one-decimal gain, for example `+2.5dB`.
- Preserve source format/subtype when feasible.
