# Quick Capture Specification

## Purpose

Define how Aura captures a new item due today from a short draft, including validation and field clearing behavior.

## Requirements

### Requirement: Quick capture creates an item due today

The system SHALL create an `AuraItem` with the trimmed draft as its title, `dueDate` set to the start of the current local day, `isCompleted` set to false, and `createdAt` set to the capture time when the user submits a non-empty draft.

#### Scenario: Capture with Return

- **WHEN** the user types "Plan the week" in the quick capture field and presses Return
- **THEN** a non-completed item titled "Plan the week" due today is saved

#### Scenario: Surrounding whitespace is trimmed

- **WHEN** the user submits "  Review budget  "
- **THEN** the saved title is "Review budget"

### Requirement: Empty drafts are rejected

The system SHALL NOT create an item when the draft is empty or whitespace-only, and SHALL show an inline validation message.

#### Scenario: Empty draft

- **WHEN** the user submits an empty quick capture field
- **THEN** no item is saved and a validation message is shown

#### Scenario: Whitespace-only draft

- **WHEN** the user submits a draft containing only spaces
- **THEN** no item is saved and a validation message is shown

### Requirement: Draft clears after a successful capture

The system SHALL clear the quick capture field and validation message only after an item is successfully saved.

#### Scenario: Successful capture clears the field

- **WHEN** a valid item is saved
- **THEN** the quick capture field is empty and no validation message is shown
