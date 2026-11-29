## Why

Aura needs one calm place to see what matters today and to capture a thought without leaving that screen. The current scaffold only shows a greeting; this first slice establishes the daily workflow.

## What Changes

- Replace the placeholder Home screen with a Today view listing life items due today.
- Add inline quick capture at the top of Today; Return saves a non-empty title as due today.
- Allow marking a Today item complete; completed items move to a completed section.
- Persist items locally with SwiftData using a versioned `AuraSchemaV1`.
- Add unit tests for capture validation, due-date assignment, and completion behavior.

## Capabilities

### New Capabilities

- `today-view`: Shows items due today, an empty state, and a completed section.
- `quick-capture`: Adds a non-empty item due today from the Today screen.

### Modified Capabilities

- None.

## Non-goals

- No CloudKit sync, recurring items, notifications, tags, projects, or additional domains.
- No editing or deleting items beyond marking them complete.
- No new tabs or navigation surfaces.

## Impact

- `Aura/Features/Today`: Today view and ViewModel replace the greeting placeholder.
- `Aura/Models`: first `@Model` and `AuraSchemaV1`; container configuration in `Aura/App`.
- `AuraTests`: ViewModel tests for capture and completion.
- `ai/manifest.json`: update key files if names change.
- `CURRENT_PROJECT_VERSION` remains 1 because this introduces the first schema.
