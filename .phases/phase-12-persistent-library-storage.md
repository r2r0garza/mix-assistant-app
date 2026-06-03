# Phase 12 - Persistent Library Storage

## Objective

Add a durable local library store so folder names, session names, and saved analysis data survive app relaunches and, on macOS, remain on disk in `~/.mix-assistant` even if the app bundle is removed and reinstalled.

## Scope

- Create a native persistence service for the Mix Assistant library.
- On macOS, use `~/.mix-assistant` as the storage root.
- Use a versioned JSON schema so future migrations can evolve stored data without losing user sessions.
- Store lightweight sidebar/library data separately from larger analysis snapshots:
  - `manifest.json`: schema version, app/build metadata if useful, last migration, and store timestamps.
  - `folders.json`: folder ids, display names, ordering, source path/bookmark metadata, created/updated timestamps, and contained session ids.
  - `sessions.json`: session ids, display names, folder ownership, selected genre, mix intent, active/full analysis mode, source summary, latest analysis id, created/updated timestamps, and archived/deleted state if needed.
  - `analysis/<analysis-id>.json`: persisted `AnalysisResult` snapshots and enough import metadata to restore result views without rerunning analysis.
- Keep decoded PCM buffers and gain-applied exports out of the library store unless a later phase explicitly adds a cache.
- Read the JSON store at startup and populate the sidebar from saved folders and sessions.
- Persist newly created folders and sessions immediately after successful creation.
- Persist new or updated analysis snapshots after analysis and reanalysis complete.
- Update or remove matching JSON records when folders or sessions are renamed, moved, archived, or deleted.
- Use atomic writes: write to a temporary file, fsync where practical, then replace the target file.
- Add corruption handling:
  - preserve unreadable files with a `.corrupt-<timestamp>` suffix before recreating defaults.
  - surface a nonblocking warning in the app if recovery was needed.
- Add a storage abstraction so UI code talks to async library APIs, not raw file paths.
- Keep platform-specific storage resolution isolated:
  - macOS uses `~/.mix-assistant`.
  - iOS/iPadOS should use an app-supported documents or application-support location unless a later product decision adds iCloud, app groups, or user-selected external storage. App uninstall on iOS/iPadOS removes the app container, so persistence across uninstall is not guaranteed there without one of those mechanisms.

## Out Of Scope

- Cloud sync.
- User accounts or network storage.
- Keeping the original Python server, web frontend, or API upload lifecycle.
- Persisting large decoded audio buffers.
- Guaranteeing iOS/iPadOS data survives app uninstall without iCloud, external document storage, or another explicit product decision.
- Rewriting analysis formulas or recommendation behavior.

## Recommended Data Pattern

Use a small JSON document store rather than SwiftData as the source of truth for this library. SwiftData is useful for app-local state, but a plain versioned JSON store in `~/.mix-assistant` is easier to preserve, inspect, migrate, back up, and recover after reinstall on macOS.

Use stable ids instead of names as primary keys:

- Folder id: UUID string.
- Session id: UUID string.
- Analysis id: UUID string.

Names remain editable display values. Folder/session relationships should be represented by ids so renames do not require rewriting nested analysis payloads.

Suggested root layout:

```text
~/.mix-assistant/
  manifest.json
  folders.json
  sessions.json
  analysis/
    <analysis-id>.json
```

## Definition Of Done

- Launching the app creates `~/.mix-assistant` on macOS if it does not already exist.
- Startup reads saved folders and sessions and uses them to populate the sidebar before any new import is required.
- Creating, renaming, moving, archiving, or deleting a folder updates the persisted folder map.
- Creating, renaming, moving, archiving, or deleting a session updates the persisted session map.
- Completing an analysis or reanalysis writes a persisted analysis snapshot and updates the owning session's `latestAnalysisID`.
- Deleting a session removes or tombstones its analysis snapshots according to the chosen deletion policy.
- Deleting a folder updates child sessions according to the chosen policy: delete, archive, or move to an unfiled section.
- Store writes are atomic enough that a crash during save does not leave partially written JSON as the only copy.
- Corrupt JSON files are preserved for debugging and replaced with safe defaults.
- UI code does not directly read or write `~/.mix-assistant`; it uses the persistence service.

## User-Testable Checks

- Launch the app, create two folders and multiple sessions, quit, relaunch, and confirm the sidebar is restored.
- Run analysis for a session, quit, relaunch, and confirm the session opens to the saved result without rerunning analysis.
- Rename a folder and a session, quit, relaunch, and confirm the new names persist.
- Delete a session, quit, relaunch, and confirm it does not reappear and its analysis snapshot follows the selected deletion policy.
- Delete a folder, quit, relaunch, and confirm child sessions follow the selected folder-deletion behavior.
- Remove the macOS app bundle, reinstall/rebuild it, relaunch, and confirm data still loads from `~/.mix-assistant`.

## Validation

- Run `BuildProject`.
- Run unit tests for storage root resolution, default store creation, schema decoding, schema migration, atomic write behavior, and corruption recovery.
- Run service tests for create, rename, move, delete, startup load, and analysis snapshot persistence.
- Add a UI test or integration test that seeds a temporary store, launches the app, and verifies sidebar population.
- Confirm tests use an injected temporary storage root, never the real `~/.mix-assistant`.

## Completion Notes

Status: Not started

Record the final schema, deletion policy, migration decisions, and any iOS/iPadOS storage tradeoffs here.
