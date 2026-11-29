## Context

Aura currently has a placeholder Home view with no persistence. This change introduces the first user-visible workflow: see what is due today and capture a new item inline. Constraints are SwiftUI + SwiftData on iOS 17+, `@Observable` ViewModels, and no new tabs or navigation surfaces.

## Goals / Non-Goals

**Goals:**

- Show active items due today and a separate completed section.
- Add a non-empty item due today from an inline field with Return.
- Persist items locally with SwiftData.
- Cover capture validation, due-date assignment, and completion with tests.

**Non-Goals:**

- CloudKit sync, notifications, recurrence, tags, projects, or extra domains.
- Editing, deleting, or rescheduling items.
- Home-screen widgets or new tabs.

## Decisions

1. **Single `AuraItem` model.** Fields: `id: UUID`, `title: String`, `dueDate: Date?`, `isCompleted: Bool`, `createdAt: Date`. No relationships. This is the smallest shape that supports Today filtering, ordering, and completion. A separate task/note split was considered and rejected until the product needs distinct behavior.
2. **Schema `AuraSchemaV1`.** Introduced in `Aura/Models/` and registered by the container in `AuraApp`. `CURRENT_PROJECT_VERSION` stays at `1` because this is the first schema. Any later field, relationship, or rename must increment it.
3. **`@Query` in the view, mutations in the ViewModel.** `TodayView` owns the query and passes `modelContext` to `TodayViewModel`. `@Observable` replaces the placeholder greeting logic. Querying in the ViewModel was rejected because AGENTS.md requires queries in views.
4. **Normalized due date.** Quick capture sets `dueDate` to the start of the current local day; the Today query uses the start/end bounds of the current local day. This keeps filtering deterministic across time zones.
5. **Trimmed input validation.** The ViewModel trims whitespace, rejects empty drafts with an inline message, and clears the draft only after a successful save.
6. **Completion is state, not removal.** Toggling completion flips `isCompleted`; the item moves to a completed section. Deletion is deferred.

## Risks / Trade-offs

- **Local-only data:** items are lost if the device is wiped. → Acceptable for the first slice; no CloudKit until explicitly specced.
- **Day boundary:** an open view will not automatically refresh at midnight. → Compute bounds on appear and add a live refresh in a later change if needed.
- **Schema evolution:** future model edits require a version bump. → AGENTS.md already makes this binding.

## Migration Plan

Add `AuraSchemaV1` and the container, replace the placeholder Home screen, run the build and test commands from `ai/manifest.json`, then archive. Rollback is a straightforward commit revert; there is no earlier persisted schema to migrate.

## Open Questions

None for this slice.
