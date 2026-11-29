# Today View Specification

## Purpose

Define how Aura presents items due today, separating active work from completed items and providing a clear empty state.

## Requirements

### Requirement: Active items due today are listed

The system SHALL display every non-completed `AuraItem` whose `dueDate` falls within the current local day, ordered by `createdAt` ascending.

#### Scenario: Items due today appear

- **WHEN** the Today view appears with two saved items due today
- **THEN** both titles appear in the active section ordered by creation time

#### Scenario: Items outside today are hidden

- **WHEN** a saved item has a due date outside the current local day or no due date
- **THEN** it is not shown in the active Today section

### Requirement: Empty state is shown

The system SHALL show an empty-state message when no active items are due today.

#### Scenario: No active items due today

- **WHEN** the Today view appears with no active items due today
- **THEN** an empty-state message is shown

### Requirement: Completed items are separated

The system SHALL show completed items due today in a distinct completed section and exclude them from active ordering.

#### Scenario: Item is marked complete

- **WHEN** the user toggles completion for an active item
- **THEN** the item moves to the completed section and no longer appears in active ordering
