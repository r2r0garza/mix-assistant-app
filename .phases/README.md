# Native Migration Phases

These files define the step-by-step migration from the reference Python/Next.js app to a native SwiftUI app for macOS, iOS, and iPadOS.

Each phase has:

- Scope: what may change in that phase.
- Out of scope: what should wait.
- Definition of done: user-testable completion criteria.
- Validation: builds, tests, and manual checks.

## Phase Order

1. [Phase 01 - Native Domain Model And Constants](phase-01-native-domain-model-and-constants.md)
2. [Phase 02 - Audio Loading And Measurement](phase-02-audio-loading-and-measurement.md)
3. [Phase 03 - Recommendation Engine](phase-03-recommendation-engine.md)
4. [Phase 04 - Import Analysis And Export Services](phase-04-import-analysis-and-export-services.md)
5. [Phase 05 - SwiftUI Product UI](phase-05-swiftui-product-ui.md)
6. [Phase 06 - Parity And Hardening](phase-06-parity-and-hardening.md)
7. [Phase 07 - Cleanup And Commit Readiness](phase-07-cleanup-and-commit-readiness.md)
8. [Phase 08 - Expanded Recommendation Output Model](phase-08-expanded-recommendation-output-model.md)
9. [Phase 09 - Expanded Instrument Classification](phase-09-expanded-instrument-classification.md)
10. [Phase 10 - Expanded Relationship And Target Rules](phase-10-expanded-relationship-and-target-rules.md)
11. [Phase 11 - Expanded Warnings And Parity](phase-11-expanded-warnings-and-parity.md)
12. [Phase 12 - Persistent Library Storage](phase-12-persistent-library-storage.md)
13. [Phase 13 - Additional Tom And Kick Sub Classification](phase-13-additional-tom-and-kick-sub-classification.md)

## Working Rule

Do not start a later phase until the current phase's definition of done is satisfied or the exception is recorded in that phase file. If the implementation reveals that a phase needs to split, add a new phase file rather than expanding scope silently.
