# Phase 03 - Recommendation Engine

## Objective

Port the pure recommendation, classification, grouping, and collision logic from Python into Swift while preserving LUFS-based behavior.

## Scope

- Port filename-based track detection from `track_detection.py`.
- Port raw, capped, and final track gain recommendation logic from `recommendations.py`.
- Preserve LUFS target midpoint behavior.
- Preserve peak-headroom capping and profile max boost capping.
- Preserve confidence calculation.
- Port final cross-track relationship adjustments:
  - backing vocals below lead vocal.
  - overheads, rooms, and hi-hat below kick/snare anchors.
  - guitar and lead guitar below lead vocal context.
- Port group membership, group/bus recommendation, and internal-balance checks from `groups.py`.
- Port collision pair list, severity scoring, band frequency choice, and suggestions from `collisions.py`.
- Add unit tests for each pure logic area.

## Out Of Scope

- Native file picker and document workflow.
- Gain-applied export.
- Full UI presentation.
- New recommendation formulas not present in the reference app.

## Definition Of Done

- Given synthetic track metrics, the Swift recommendation engine returns the same raw, capped, final, and `rec_gain` values as the Python reference within rounding tolerance.
- LUFS-unavailable tracks are held at 0 dB and get the matching warning.
- Positive gain caps produce the same warnings as the reference.
- Type overrides recompute target ranges and recommendations.
- Group overrides affect group membership.
- Group gain is approved only when internal balance passes.
- Collision severity and suggestions match reference behavior for representative competing pairs.
- All recommendation logic is testable without launching the app UI.

## User-Testable Checks

- Use a debug/test fixture set with known track names such as kick, snare, bass, guitar, and vocal lead.
- Confirm changing a track type changes its target and recommendation.
- Confirm backing vocal recommendations keep adjusted level below lead vocal.
- Confirm a hot peak prevents excessive positive gain.
- Confirm a known kick/bass overlap reports a low-end collision suggestion.

## Validation

- Run `BuildProject`.
- Run recommendation, group, collision, and filename-detection unit tests.
- Compare a small synthetic parity dataset against the Python reference outputs.

## Completion Notes

Status: Completed

Implemented native pure recommendation logic in `RecommendationEngine`:

- Filename track detection follows the reference rule order and substring behavior.
- Track gain recommendations use LUFS target midpoints, peak/true-peak safety capping, profile max boost capping, warnings, and confidence modifiers.
- Final cross-track relationship caps preserve lead vocal, drum anchor, hi-hat, ambience, and guitar context behavior.
- Group membership, group overrides, bus gain approval, and internal-balance checks are ported as pure logic. Native group bus level/peak values are supplied through `GroupMeasurement`; Phase 04 can populate these from summed native audio buffers.
- Collision pair detection, band scoring, severity thresholds, low-end profile modifier, rounded frequency selection, and suggestions are ported.

No intentional warning or suggestion wording changes from the reference behavior.
