# Phase 07 - Cleanup And Commit Readiness

## Objective

Prepare the repository for a clean commit and ongoing native development after the migration foundation is in place.

## Scope

- Decide what parts of `.ReferenceApp` should remain in git as source reference.
- Remove generated artifacts only after explicit approval.
- Add or update `.gitignore` entries for generated reference artifacts and native build output.
- Confirm `.plan/` and `.phases/` accurately describe completed work and remaining work.
- Remove obsolete starter code if still present.
- Verify naming, file organization, and test organization are coherent.
- Run final build and test pass.

## Out Of Scope

- Deleting reference source files needed for parity.
- Adding new app features.
- Formula changes.

## Definition Of Done

- `git status` no longer shows accidental generated artifacts intended to be ignored.
- The native app builds.
- Unit and UI tests pass, or known failures are documented with reason.
- `AGENTS.md`, `.plan/`, and `.phases/` match the implemented architecture.
- The repository is ready for a meaningful commit.

## User-Testable Checks

- Review `git status --short` and confirm only intentional files are tracked.
- Open the app in Xcode, build it, and run it.
- Run the test suite.
- Confirm reference source files still exist for future parity work.

## Validation

- Run `BuildProject`.
- Run all tests.
- Inspect `git status --short`.
- Confirm generated folders such as `.venv`, `.pytest_cache`, `node_modules`, `.next`, `out`, backend `build`, and `__pycache__` are not accidentally staged unless explicitly desired.

## Completion Notes

Status: Not started

Record cleanup decisions and any retained reference artifacts here.
