## 1. Data layer

- [x] 1.1 Add `AuraItem` `@Model` and `AuraSchemaV1` in `Aura/Models/` with `id`, `title`, `dueDate`, `isCompleted`, and `createdAt`
- [x] 1.2 Configure the `ModelContainer` for `AuraSchemaV1` in `Aura/App/AuraApp.swift`
- [x] 1.3 Add the new model files to the Xcode target and confirm the build command passes

## 2. ViewModel and tests

- [x] 2.1 Replace `HomeViewModel` with `TodayViewModel` exposing `draftTitle`, `validationMessage`, `addItem(modelContext:)`, `toggleCompletion(_:modelContext:)`, and current-day bounds
- [x] 2.2 Add tests for trimmed titles, empty and whitespace-only rejection, today due-date assignment, and completion toggling
- [x] 2.3 Confirm the test command passes

## 3. Today view and integration

- [x] 3.1 Replace `HomeView` with `TodayView` using `@Query` filtered to the current local day, with active and completed sections
- [x] 3.2 Add the inline quick capture field with Return submission, inline validation, and an empty state
- [x] 3.3 Update `ContentView` and `ai/manifest.json` key files to reference `TodayView` and `TodayViewModel`
- [x] 3.4 Confirm the build and test commands pass

## 4. Documentation and validation

- [x] 4.1 Update `README.md` with Today/capture behavior and rerun the build command
- [x] 4.2 Run `openspec validate today-capture --strict` and rerun the test command
