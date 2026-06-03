# Phase 11 - Expanded Warnings And Parity

## Objective

Add warnings and parity coverage for the expanded instrument taxonomy so conservative recommendations are explainable, testable, and stable across old and new source types.

## Scope

- Add drum warnings:
  - snare bottom should support snare top, not replace it.
  - snare bottom louder than snare top; check phase/polarity and balance.
  - kick, snare, or tom sample louder than acoustic source.
  - sample reinforcement may dominate original drum source.
  - sparse cymbal accent detected; avoiding aggressive normalization.
  - china cymbal can become harsh quickly; recommendation is conservative.
  - ride is rhythmically important but should not dominate the drum image.
  - close cymbal mic may be too loud relative to overheads/kick/snare.
- Add bass warnings:
  - Bass DI and bass amp both detected; evaluate combined bass balance.
  - Bass synth may conflict with kick/sub low end.
  - Ambiguous bass classification; verify bass guitar vs orchestral bass.
- Add guitar warnings:
  - Guitar DI detected; may be a reamp source and not intended for mix balance.
  - Guitar DI and guitar mic/IR both detected; avoid double-counting.
  - Guitar IR and guitar mic may represent alternate tones; check overlap/duplicates.
  - Lead guitar may mask lead vocal if both are active.
- Add strings, brass, and orchestra warnings:
  - possible masking of lead vocal by upper strings/brass.
  - low strings may conflict with bass/kick.
  - string sample may dominate live strings if over-boosted.
  - brass can dominate quickly; recommendation is conservative.
  - trumpets may mask lead vocal.
  - tuba may conflict with bass guitar or kick.
- Add woodwind warnings:
  - woodwind may mask lead vocal if too forward.
  - flute can become piercing.
  - bassoon may conflict with low-mid instruments.
- Add keys, harp, synth, and orchestral percussion warnings:
  - piano low end may conflict with bass/kick.
  - bright piano may mask lead vocal.
  - harp boost should be conservative unless featured.
  - sparse orchestral accent detected; avoiding aggressive normalization.
  - timpani may conflict with kick/bass low end.
  - mallet percussion may become too forward if normalized aggressively.
- Lower confidence and warn when classification is uncertain instead of making aggressive guesses.
- Add parity and regression fixtures for representative expanded taxonomy cases.
- Update `.plan/analysis-parity-checklist.md` if the expanded taxonomy creates new parity expectations.

## Out Of Scope

- Adding new warning UI surfaces beyond existing result presentation.
- Rewriting the recommendation engine.
- Removing existing warnings or changing their wording unless required by additive behavior.
- Generated-reference cleanup.

## Definition Of Done

- Warnings are deterministic and covered by unit tests.
- Existing warning behavior for old track types still passes unchanged.
- Expanded taxonomy warnings appear only when their relationship or source context applies.
- Uncertain classifications lower confidence and add a warning.
- Parity fixtures document expected raw, capped, final, confidence, family, source type, role, group, and warnings for representative new cases.
- User-facing warning text is clear enough to explain why the engine avoided an aggressive gain move.

## User-Testable Checks

- Analyze a set containing `snare top`, `snare bottom`, `kick sample`, `bass di`, `bass amp`, `guitar di`, `guitar mic`, `lead vocal`, `violins`, `trumpet`, `flute`, `piano`, and `timpani`.
- Confirm contextual warnings appear for support, masking, phase/polarity, low-end, reamp, and sparse-accent risks.
- Confirm warnings do not appear on unrelated tracks.
- Confirm confidence is lower for ambiguous bass or uncertain source classifications.

## Validation

- Run `BuildProject`.
- Run all native unit tests.
- Run warning regression tests for old and new source types.
- Run fixture parity comparisons for expanded taxonomy cases.
- Record any intentional differences from the Python reference, since these taxonomy additions are beyond the original reference behavior.

## Completion Notes

Status: Complete

Warning wording decisions:

- Added deterministic source/type warnings for conservative source classes: sparse cymbal accents, china cymbal harshness, ride balance, guitar DI reamp sources, brass, flute, harp, sparse orchestral accents, and mallet percussion.
- Added context warnings during final relationship evaluation so warnings only appear when supporting sources are present: snare top/bottom, acoustic drum plus sample reinforcement, bass DI plus amp, bass synth plus kick/bass, guitar DI plus mic/IR, guitar mic plus IR, lead guitar plus lead vocal, orchestral sections plus lead vocal, low strings/tuba/timpani plus kick/bass, and piano plus kick/bass or lead vocal.
- Ambiguous bare `bass` classification now warns to verify bass guitar vs orchestral bass and lowers confidence through the existing warning-confidence path.

Parity fixture coverage:

- `RecommendationEngineTests.phaseElevenTypeWarningsAndAmbiguousBassClassificationAreDeterministic` covers deterministic type warnings and ambiguous bass confidence.
- `RecommendationEngineTests.phaseElevenContextWarningsCoverExpandedTaxonomyRelationships` covers the phase user-testable source set and verifies support, masking, phase/polarity, low-end, reamp, and sparse/accent risks.
- Existing phase 8-10 tests continue to cover raw/capped/final gain values, confidence recalculation, family/source type/role metadata, relationship caps, groups, and expanded collisions.

Intentional deviations:

- These warning rules are native expanded-taxonomy behavior beyond the original Python reference app. They are documented in `.plan/analysis-parity-checklist.md` as native additions instead of exact Python parity expectations.
