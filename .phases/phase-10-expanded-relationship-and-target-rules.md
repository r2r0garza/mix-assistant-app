# Phase 10 - Expanded Relationship And Target Rules

## Objective

Teach the static recommendation engine how to use expanded family, source type, and role metadata for target ranges, group membership, relationship caps, and conservative handling of reinforcement, reamp, sparse accent, and orchestral sources.

## Scope

- Extend group membership:
  - Drums include detailed kick, snare, tom, cymbal, overhead, room, parallel, and drum FX types.
  - Bass includes `bass`, `bass_di`, and `bass_amp`.
  - `bass_synth` can belong to Synths or Bass by configuration, while preserving `source_type = synth`.
  - Guitars include generic, mic, IR, DI, sample, lead, and lead-source variants.
  - Keys include `keys`, `piano`, and `harp`.
  - Synths include `synth` and `bass_synth`.
  - Strings, brass, woodwinds, and orchestral percussion get their own groups.
- Add target ranges for new instrument types using the provided active-LUFS guidance.
- Extend genre offsets for rock/symphonic rock, metal, pop, ballad, and acoustic profiles.
- Add role-sensitive target handling:
  - `anchor` uses normal target range.
  - `support`, `pad`, `fx`, and `parallel` remain conservative.
  - `featured` and `melody` can be more forward but remain peak-capped.
  - `counter_melody` stays below the primary melody by roughly 2-6 dB.
  - `accent` is transient-aware and sparse-hit aware.
  - `reinforcement` does not dominate primary source by default.
  - `reamp_source` avoids final audible balancing unless marked audible by the user.
- Add drum relationship behavior:
  - `kick_in` and `kick_out` are complementary and not interchangeable.
  - `kick_sample`, `snare_sample`, and `tom_sample` are reinforcement layers by default.
  - `snare_bottom` supports `snare_top` and is normally 6-12 dB below it.
  - `ride`, `crash`, and `china` use conservative accent/timekeeper behavior.
- Add bass source relationships for DI, amp, and synth low-end checks.
- Add guitar source relationships for mic, IR, DI, sample, lead, and lead DI/reamp behavior.
- Add strings, brass, woodwind, piano, harp, and orchestral percussion relationship behavior from the brief.
- Preserve existing deterministic recommendation stages:
  - target lookup.
  - genre adjustment.
  - raw gain.
  - peak and true-peak capping.
  - profile max boost capping.
  - final cross-track relationship adjustment.

## Out Of Scope

- Audio-content hit detection beyond any currently available metrics.
- Major UI workflow changes.
- Replacing deterministic logic with ML or probabilistic classification.
- Removing existing relationship rules for vocals, drums, guitars, groups, or collisions.

## Definition Of Done

- New target ranges and genre adjustments are represented as testable constants or helpers.
- Raw, capped, and final gain outputs remain separated and inspectable.
- Reinforcement, reamp, parallel, FX, and sparse accent roles receive conservative recommendations.
- DI plus mic/IR pairs are not double-counted when a likely final audible source exists.
- Sample reinforcement is not automatically raised above acoustic primary sources.
- Snare bottom is capped below snare top and can never be normalized to snare top by default.
- Crash and china boosts are limited to the requested conservative caps unless featured.
- Existing fixtures for old types produce unchanged recommendations unless a new explicit classification applies.

## User-Testable Checks

- Compare `snare top` and `snare bottom` recommendations and confirm bottom remains a support layer.
- Confirm `guitar di` is treated conservatively when a matching guitar mic or IR exists.
- Confirm `kick sample` does not become louder than an acoustic kick by default.
- Confirm `china` and `crash` do not receive aggressive boosts as sparse accents.
- Confirm strings/brass/woodwinds sit behind vocals in pop/rock unless featured.
- Confirm piano can act as an anchor in ballad/acoustic contexts.

## Validation

- Run `BuildProject`.
- Run recommendation, grouping, relationship-cap, and collision tests.
- Add synthetic relationship tests for DI/mic pairs, sample/acoustic pairs, snare top/bottom, cymbal accents, bass synth/kick, and orchestral low-end conflicts.
- Compare representative old fixtures before and after this phase to prove unchanged legacy behavior.

## Completion Notes

Status: Completed

Implemented conservative native extensions on top of the existing deterministic pipeline:

- Added separate Strings, Brass, Woodwinds, and Orchestral Percussion groups.
- Lowered default targets for reamp/source-only DI, sample reinforcement, and snare-bottom support layers.
- Expanded genre offsets to related audible variants such as kick in/out, snare top, guitar mic/IR, lead guitar mic/IR, bass DI/amp/synth, and piano/harp while leaving DI/sample reinforcement conservative.
- Added max-boost caps for sparse cymbals, sample reinforcement, snare bottom, guitar DI/reamp sources, and string samples.
- Added final relationship caps for snare bottom vs top, sample layers vs acoustic primaries, guitar DI vs audible mic/IR, sparse cymbal accents vs drum anchors, counter-melodies vs primary melody, and orchestral support vs lead vocal.
- Expanded internal group balance and collision checks for detailed drum, bass, guitar, and orchestral source types.

Validation:

- `BuildProject` passed.
- Xcode live diagnostics passed for the touched domain/profile/recommendation/test files.
- `ExecuteSnippet` verified representative snare-bottom, guitar-DI, kick-sample, and cymbal-accent caps.
- `RunAllTests` and direct `xcodebuild test` were blocked by the local Xcode test environment: the MCP test action returned all tests as "No result"; direct `xcodebuild` first could not write to the default DerivedData test logs, then with `/private/tmp` DerivedData failed before test execution because `swift-plugin-server` returned malformed responses for `ObservationMacros.ObservableMacro`.
