# Phase 09 - Expanded Instrument Classification

## Objective

Expand filename-based instrument classification to recognize detailed drum, bass, guitar, orchestral, keys, synth, and percussion sources while preserving the current classifier's deterministic behavior.

## Scope

- Add detailed drum and cymbal types:
  - `kick_in`, `kick_out`, `kick_sample`
  - `snare_top`, `snare_bottom`, `snare_sample`
  - `tom_hi`, `tom_mid`, `tom_floor`, `tom_sample`
  - `ride`, `crash`, `china`
- Add bass types:
  - `bass_di`, `bass_amp`, `bass_synth`, `orchestral_bass`.
- Add guitar types:
  - `guitar_mic`, `guitar_ir`, `guitar_di`, `guitar_sample`
  - `guitar_lead_mic`, `guitar_lead_ir`, `guitar_lead_di`, `guitar_lead_sample`.
- Add strings:
  - `violin`, `viola`, `cello`, `orchestral_bass`, `string_section`, `string_sample`, `string_ensemble`.
- Add brass:
  - `horn`, `trumpet`, `trombone`, `tuba`, `brass_section`.
- Add woodwinds:
  - `flute`, `clarinet`, `oboe`, `bassoon`, `woodwind_section`.
- Add keys and harp:
  - `piano`, `harp`.
- Add orchestral percussion:
  - `timpani`, `orchestral_percussion`, `mallet_percussion`.
- Port the provided phrase and abbreviation rules for each new type.
- Preserve ambiguity behavior:
  - `bass` alone in rock/pop remains bass guitar.
  - `basses`, `double bass`, `contrabass`, `upright bass`, and `orchestral bass` map to `orchestral_bass` unless context indicates bass guitar.
  - `bass synth`, `synth bass`, `sub bass`, and `808 bass` map to `bass_synth` with `source_type = synth`.
- Ensure rule ordering handles specific variants before generic fallbacks:
  - sample before generic drum source.
  - DI, amp, mic, and IR before generic guitar/bass.
  - lead guitar variants before rhythm guitar variants where names are explicit.

## Out Of Scope

- Changing gain formulas.
- Adding ML or audio-content classification.
- UI controls for manual role or source overrides unless already supported.
- Changing existing type override behavior beyond adding new enum cases.

## Definition Of Done

- Every supplied phrase maps to the expected instrument type in unit tests.
- Existing phrase tests for old supported types still pass.
- Generic fallback behavior remains stable for `kick`, `snare`, `tom`, `bass`, `guitar`, `guitar_lead`, `keys`, `synth`, vocals, ambience, parallel, and FX.
- Ambiguous bass cases have explicit tests and confidence/warning behavior is documented for uncertain names.
- Default family, source type, and role values are assigned consistently for every classified type.

## User-Testable Checks

- Analyze filenames such as `kick in.wav`, `snare bottom.wav`, `bass di.wav`, `lead guitar ir.wav`, `violins.wav`, `brass section.wav`, `flute.wav`, `grand piano.wav`, and `timpani.wav`.
- Confirm each result displays the expected instrument type and metadata.
- Confirm a generic `bass.wav` remains bass guitar in rock/pop profiles.
- Confirm `double bass.wav` and `synth bass.wav` do not collapse to generic bass guitar.

## Validation

- Run `BuildProject`.
- Run classifier and type-override unit tests.
- Add phrase-table tests for all new classification rules.
- Run recommendation tests to ensure additive cases did not alter existing fixture results.

## Completion Notes

Status: Implemented

Added explicit `TrackType` cases, default metadata, base targets, group membership, and filename phrase rules for the detailed phase 9 instrument taxonomy.

Classifier ordering is specific-first: drum samples and close-mic variants precede generic drum fallbacks; bass synth/orchestral/DI/amp precede generic bass; lead-guitar source variants precede generic lead guitar and rhythm-guitar variants; orchestral sections and named instruments precede broad keys/synth fallbacks.

Ambiguous bass handling is token/phrase based. `bass.wav` remains generic bass guitar, `double bass.wav`, `contrabass.wav`, `upright bass.wav`, `basses.wav`, and `orchestral bass.wav` classify as `orchestral_bass`, and `bass synth.wav`, `synth bass.wav`, `sub bass.wav`, and `808 bass.wav` classify as `bass_synth` with synth source metadata. Token boundaries intentionally prevent `bassoon.wav` from matching generic bass.

Record classifier ordering decisions, ambiguity handling, and any intentionally unsupported phrases here.
