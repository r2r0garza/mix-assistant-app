# Phase 08 - Expanded Recommendation Output Model

## Objective

Extend the native recommendation data model so the engine can represent richer instrument taxonomy, source intent, role intent, and gain-stage transparency without removing existing supported track types or behavior.

## Scope

- Preserve all existing track types:
  - `kick`, `snare`, `tom`, `hihat`, `overhead`, `room`, `drum_parallel`, `drum_fx`, `bass`, `guitar`, `guitar_lead`, `vocal_lead`, `vocal_bv`, `keys`, `synth`, `unknown`.
- Add family values:
  - `drums`, `cymbals`, `bass`, `guitars`, `vocals`, `keys`, `synths`, `strings`, `brass`, `woodwinds`, `orchestral_percussion`, `fx`, `unknown`.
- Add source type values:
  - `acoustic`, `electric`, `di`, `amp`, `mic`, `ir`, `sample`, `synth`, `parallel`, `fx`, `room`, `overhead`, `unknown`.
- Add or confirm role values:
  - `anchor`, `support`, `featured`, `melody`, `counter_melody`, `pad`, `accent`, `reinforcement`, `reamp_source`, `fx`, `parallel`.
- Add these recommendation output fields if they are not already present:
  - `instrument_type`
  - `family`
  - `source_type`
  - `role`
  - `target_range`
  - `genre_adjusted_target`
  - `raw_gain_recommendation`
  - `capped_gain_recommendation`
  - `final_gain_recommendation`
  - `confidence`
  - `warnings`
- Add deterministic mapping helpers for instrument type to default family, source type, and role.
- Update serialization, test fixtures, and UI-facing view models only where needed to expose the expanded fields.

## Out Of Scope

- New filename classification rules.
- New target range formulas.
- New relationship caps or warning generation.
- UI redesign.
- Removing or renaming existing public behavior.

## Definition Of Done

- The native app builds with the expanded enums and output fields on macOS, iOS, and iPadOS targets.
- Existing recommendation tests still pass without requiring fixture rewrites beyond additive fields.
- Every supported instrument type has a deterministic default family, source type, and role.
- Unknown or uncertain tracks remain representable as `unknown` without crashing or forcing a confident classification.
- Existing output consumers continue to receive raw, capped, final, confidence, and warnings data.

## User-Testable Checks

- Run an existing fixture set and confirm all previous track types still produce recommendations.
- Inspect a result for a known track and confirm it includes instrument type, family, source type, role, target range, genre-adjusted target, raw gain, capped gain, final gain, confidence, and warnings.
- Confirm unknown filenames still analyze and report `unknown` metadata.

## Validation

- Run `BuildProject`.
- Run native unit tests for domain enum coverage and output construction.
- Add focused tests for default metadata mapping across old and new family/source/role values.

## Completion Notes

Status: Not started

Record additive output-model decisions and compatibility notes here.
