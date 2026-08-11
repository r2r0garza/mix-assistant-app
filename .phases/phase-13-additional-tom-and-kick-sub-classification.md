# Phase 13 - Additional Tom And Kick Sub Classification

## Objective

Update tom and kick classification to recognize common DAW and export naming conventions, add `kick_sub` as a reinforcement source type, and preserve deterministic ordering for rack tom, floor tom, and kick sub decisions.

## Scope

- Expand rack tom classification for `tom_hi`:
  - `rack tom`
  - `racktom`
  - `rack tom 1`
  - `racktom1`
  - `racktom 1`
  - `rack 1`
  - `tom 1`
  - `tom1`
  - `high tom`
  - `hi tom`
  - `tom high`
  - `rack high`
- Expand rack tom classification for `tom_mid`:
  - `rack tom 2`
  - `racktom2`
  - `racktom 2`
  - `rack 2`
  - `tom 2`
  - `tom2`
  - `mid tom`
  - `middle tom`
  - `med tom`
  - `rack mid`
- Preserve rack tom ambiguity behavior:
  - If only one rack tom exists, classify it as `tom_hi`.
  - If two rack toms exist, classify the first as `tom_hi` and the second as `tom_mid`.
  - If ambiguity exists, use filename numbering before guessing.
- Expand floor tom classification for `tom_floor`:
  - `floor tom`
  - `floortom`
  - `floor`
  - `floor 1`
  - `floor tom 1`
  - `floortom1`
  - `floortom 1`
  - `low tom`
  - `tom low`
  - `floor low`
  - `ft`
  - `ftom`
- Ensure clear floor-tom keywords classify as `tom_floor`, not generic `tom`.
- Add a new `kick_sub` track type.
- Add kick sub classification phrases:
  - `kick sub`
  - `kick_sub`
  - `subkick`
  - `sub kick`
  - `kick low`
  - `kick lf`
  - `kick low freq`
  - `kick low frequency`
  - `yamaha skrm100`
  - `skrm100`
  - `sub mic`
  - `kick sub mic`
- Assign `kick_sub` default metadata:
  - Source type: `mic`
  - Role: `reinforcement`
  - Suggested active LUFS range: `-38` to `-32`
- Add `kick_sub` relationship behavior:
  - Low-frequency reinforcement source.
  - Should support `kick_in` and/or `kick_out`.
  - Should not dominate kick attack.
  - Should generally be lower than `kick_in` in perceived balance.
  - Use conservative boosts.
  - Reinforcement role by default.
- Add tom relationship notes:
  - `tom_hi`: attack and articulation; usually slightly brighter.
  - `tom_mid`: center body of tom fills.
  - `tom_floor`: low-end support; can conflict with bass guitar if over-emphasized.
- Add warnings:
  - Kick sub may over-emphasize low-end.
  - Kick sub may conflict with bass guitar or bass synth.
  - Kick sub louder than primary kick source.
  - Floor tom may conflict with bass guitar.
  - Floor tom may conflict with kick low-end.

## Out Of Scope

- Changing gain formulas beyond the additive `kick_sub` target behavior.
- Adding audio-content classification or ML inference.
- Reworking the broader expanded taxonomy from phases 09 through 11.
- Adding new UI controls unless existing result presentation needs the new type metadata.
- Changing generic `kick`, `tom`, or drum classification behavior except where needed for the new explicit phrases.

## Definition Of Done

- Every supplied rack tom, floor tom, and kick sub phrase maps to the expected type in unit tests.
- `kick_sub` has deterministic family, source type, role, group, relationship, active LUFS target, warning, and confidence behavior.
- Single-rack-tom and two-rack-tom sets classify deterministically as `tom_hi` and `tom_hi`/`tom_mid`.
- Filename numbering is preferred before guessing when rack tom names are ambiguous.
- Clear floor-tom phrases classify as `tom_floor` instead of generic `tom`.
- Existing phase 09 through 11 classifier, relationship, warning, and parity tests continue to pass.

## User-Testable Checks

- Analyze filenames such as `rack tom.wav`, `racktom1.wav`, `tom 2.wav`, `mid tom.wav`, `floor tom.wav`, `ft.wav`, `kick sub.wav`, `subkick.wav`, `kick lf.wav`, and `yamaha skrm100.wav`.
- Confirm rack toms, floor toms, and kick sub display the expected instrument type and metadata.
- Confirm a set containing one rack tom reports `tom_hi`.
- Confirm a set containing `rack tom 1` and `rack tom 2` reports `tom_hi` and `tom_mid`.
- Confirm a set containing `kick in`, `kick sub`, and bass guitar or bass synth produces the kick sub low-end and balance warnings.
- Confirm floor tom warnings appear only when kick or bass low-end conflicts are present.

## Validation

- Run `BuildProject`.
- Run classifier and type-override unit tests.
- Run recommendation relationship and warning regression tests.
- Add phrase-table tests for every new classification rule.
- Add parity fixtures for representative `tom_hi`, `tom_mid`, `tom_floor`, and `kick_sub` cases.
- Record any intentional differences from the Python reference, since these DAW naming additions and `kick_sub` are native expanded-taxonomy behavior.

## Completion Notes

Status: Implemented

Classifier ordering decisions:
- Explicit floor tom phrases are evaluated before generic tom phrases so clear floor names resolve to `tom_floor`.
- Explicit `tom 1` / `rack tom 1` phrases resolve to `tom_hi`; explicit `tom 2` / `rack tom 2` phrases resolve to `tom_mid`.
- Ambiguous `rack tom` / `racktom` names resolve to `tom_hi` in single-file classification. Batch classification assigns the first ambiguous rack tom to `tom_hi`, the second to `tom_mid`, and additional ambiguous rack toms to generic `tom`.
- `kick_sub` phrases are evaluated before generic `kick` phrases.

`kick_sub` decisions:
- Family: drums; source type: mic; role: reinforcement; group: Drums.
- Base active LUFS target: `-38` to `-32`.
- Max boost limit: `+4 dB`.
- Relationship cap: keep `kick_sub` at least `6 dB` below the primary `kick`, `kick_in`, or `kick_out` anchor when present.

Warning wording:
- `Kick sub should support low-end weight without dominating kick attack.`
- `Kick sub kept below primary kick source.`
- `Kick sub may over-emphasize low end.`
- `Kick sub may conflict with bass guitar or bass synth.`
- `Kick sub is louder than the primary kick source.`
- `Floor tom may conflict with bass guitar.`
- `Floor tom may conflict with kick low end.`
