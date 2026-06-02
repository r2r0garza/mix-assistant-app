# Mix Assistant Native Migration

## Goal

Rebuild the reference Mix Assistant as a native SwiftUI app for macOS, iOS, and iPadOS. The `ReferenceApp` folder is reference material only: preserve its product behavior and audio-analysis semantics, but do not keep the Python server or Next.js frontend as runtime dependencies for the native app.

## Current Repository Shape

- `mix-assistant-app.xcodeproj` and `mix-assistant-app/` are the native SwiftUI app target. It is currently a starter SwiftUI/SwiftData app and should be treated as the migration destination.
- `mix-assistant-appTests/` is the native test target.
- `.ReferenceApp/backend/` contains the Python implementation of audio analysis, recommendation logic, grouping, collision detection, upload handling, and gain-applied export.
- `.ReferenceApp/frontend/` contains the old web UI and API client flow. Use it to understand workflows and result presentation, not as a design source to copy directly.
- `.plan/` contains migration planning documents and parity checklists.

## Reference App Rules

Use `ReferenceApp/backend/app/domain/` as the source of truth for analysis behavior:

- Recommendations are based on LUFS targets, not RMS.
- RMS remains a diagnostic signal and warning input.
- Preserve integrated LUFS and active-region LUFS modes.
- Preserve peak and true-peak safety behavior where available.
- Preserve target profiles by genre and mix intent.
- Preserve role detection, type overrides, group overrides, relationship caps, bus/group recommendations, collision detection, warnings, confidence, and gain-applied export semantics.

Ignore generated artifacts when reviewing the reference app:

- `.ReferenceApp/backend/.venv/`
- `.ReferenceApp/backend/.pytest_cache/`
- `.ReferenceApp/backend/build/`
- `.ReferenceApp/backend/**/__pycache__/`
- `.ReferenceApp/frontend/node_modules/`
- `.ReferenceApp/frontend/.next/`
- `.ReferenceApp/frontend/out/`

## Native Implementation Guidance

- Prefer shared Swift domain types and services that compile for macOS, iOS, and iPadOS.
- Keep audio analysis independent of SwiftUI. UI code should call an analysis engine through async APIs.
- Use Apple platform frameworks first: `AVFoundation`, `Accelerate`, `UniformTypeIdentifiers`, Swift concurrency, and SwiftUI.
- Do not introduce a local Python server, web view frontend, or network API for core analysis.
- Port calculations conservatively and add parity tests before changing formulas.
- Keep platform differences at the file import/export and presentation layers. macOS can support folder import; iOS/iPadOS should support document-based selection of files or ZIP archives.
- Use the Swift Testing framework for unit tests and XCUITest for UI flows.

## Before Committing

The imported reference app currently appears to include large generated folders and caches. Before committing, decide whether to keep only source/reference files and remove generated artifacts from version control. Do not delete them automatically without an explicit request.

## Build And Validation

- Prefer Xcode MCP tools from this environment for project reads and builds.
- Use `BuildProject` for full native builds.
- Use `XcodeRefreshCodeIssuesInFile` for fast Swift diagnostics after edits.
- For future audio-engine work, add deterministic fixtures and parity tests against the reference Python behavior.
