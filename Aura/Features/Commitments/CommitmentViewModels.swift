import Foundation
import Observation
import SwiftData

@Observable
final class CommitmentActions {
    private(set) var lastSavedAt: Date?
    var errorMessage: String?

    private let scheduler = CommitmentNotificationScheduler.shared

    func setState(_ state: CommitmentState, for commitment: Commitment, context: ModelContext) {
        commitment.state = state
        commitment.retiredAt = state == .retired ? Date() : nil
        save(context: context)
    }

    func reflect(
        _ state: ReflectionState,
        note: String,
        on commitment: Commitment,
        existing: CommitmentReflection?,
        context: ModelContext
    ) {
        let reflection = existing ?? CommitmentReflection(
            commitmentID: commitment.id,
            day: Calendar.current.startOfDay(for: Date())
        )
        reflection.reflectionState = state
        reflection.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if existing == nil {
            context.insert(reflection)
        }
        save(context: context)
    }

    func syncNotifications(commitments: [Commitment], reflections: [CommitmentReflection]) {
        Task {
            await scheduler.sync(commitments: commitments, reflections: reflections)
        }
    }

    private func save(context: ModelContext) {
        do {
            try context.save()
            errorMessage = nil
            update()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func update() {
        lastSavedAt = Date()
    }
}

@Observable
final class CommitmentEditorViewModel {
    var statement = ""
    var reason = ""
    var type: CommitmentType = .personalGoal
    var schedule: CommitmentSchedule = .daily
    var selectedWeekdays: Set<Int> = CommitmentWeekdaySet.days(from: CommitmentWeekdaySet.weekdays)
    var hasTime = false
    var startTime = CommitmentEditorViewModel.defaultTime(hour: 9, minute: 0)
    var hasTimeWindow = false
    var endTime = CommitmentEditorViewModel.defaultTime(hour: 17, minute: 0)
    var oneTimeDate = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    var reminderEnabled = false
    var reminderMinutesBefore = 15
    var reflectionReminderEnabled = false
    var errorMessage: String?

    private(set) var isSaving = false
    private(set) var lastSavedAt: Date?
    private var editing: Commitment?

    var title: String {
        editing == nil ? "New Commitment" : "Edit Commitment"
    }

    var trimmedStatement: String {
        statement.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSave: Bool {
        guard !trimmedStatement.isEmpty else { return false }
        guard schedule != .custom || !selectedWeekdays.isEmpty else { return false }
        return true
    }

    var validationMessage: String? {
        if trimmedStatement.isEmpty {
            return "Write the promise in your own words."
        }
        if schedule == .custom && selectedWeekdays.isEmpty {
            return "Choose at least one day."
        }
        return nil
    }

    static func defaultTime(hour: Int, minute: Int) -> Date {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? Date()
    }

    func load(_ commitment: Commitment?) {
        guard let commitment else {
            reset()
            return
        }

        editing = commitment
        statement = commitment.statement
        reason = commitment.reason
        type = commitment.commitmentType
        schedule = commitment.schedule
        selectedWeekdays = CommitmentWeekdaySet.days(from: commitment.weekdayMask)
        hasTime = commitment.hasTime
        if let hour = commitment.startHour, let minute = commitment.startMinute {
            startTime = Self.defaultTime(hour: hour, minute: minute)
        }
        hasTimeWindow = commitment.hasTimeWindow
        if let hour = commitment.endHour, let minute = commitment.endMinute {
            endTime = Self.defaultTime(hour: hour, minute: minute)
        }
        oneTimeDate = commitment.oneTimeDate ?? (Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())
        reminderEnabled = commitment.reminderEnabled
        reminderMinutesBefore = commitment.reminderMinutesBefore
        reflectionReminderEnabled = commitment.reflectionReminderEnabled
    }

    func save(context: ModelContext) {
        guard canSave else {
            errorMessage = validationMessage
            return
        }
        isSaving = true
        defer { isSaving = false }

        let calendar = Calendar.current
        let target = editing ?? Commitment(statement: trimmedStatement)
        target.statement = trimmedStatement
        target.reason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        target.commitmentType = type
        target.schedule = schedule
        target.weekdayMask = mask(for: schedule, calendar: calendar)
        target.oneTimeDate = schedule == .oneTime ? calendar.startOfDay(for: oneTimeDate) : nil

        if hasTime {
            let components = calendar.dateComponents([.hour, .minute], from: startTime)
            target.startHour = components.hour
            target.startMinute = components.minute
        } else {
            target.startHour = nil
            target.startMinute = nil
        }

        if hasTimeWindow {
            let components = calendar.dateComponents([.hour, .minute], from: endTime)
            target.endHour = components.hour
            target.endMinute = components.minute
        } else {
            target.endHour = nil
            target.endMinute = nil
        }

        target.reminderEnabled = hasTime && reminderEnabled
        target.reminderMinutesBefore = reminderMinutesBefore
        target.reflectionReminderEnabled = reflectionReminderEnabled

        if editing == nil {
            context.insert(target)
            editing = target
        }

        do {
            try context.save()
            errorMessage = nil
            update()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func reset() {
        editing = nil
        statement = ""
        reason = ""
        type = .personalGoal
        schedule = .daily
        selectedWeekdays = CommitmentWeekdaySet.days(from: CommitmentWeekdaySet.weekdays)
        hasTime = false
        startTime = Self.defaultTime(hour: 9, minute: 0)
        hasTimeWindow = false
        endTime = Self.defaultTime(hour: 17, minute: 0)
        oneTimeDate = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        reminderEnabled = false
        reminderMinutesBefore = 15
        reflectionReminderEnabled = false
        errorMessage = nil
    }

    private func mask(for schedule: CommitmentSchedule, calendar: Calendar) -> Int {
        switch schedule {
        case .daily:
            return CommitmentWeekdaySet.all
        case .weekdays:
            return CommitmentWeekdaySet.weekdays
        case .weekends:
            return CommitmentWeekdaySet.weekend
        case .custom:
            return CommitmentWeekdaySet.mask(for: selectedWeekdays)
        case .oneTime:
            let weekday = calendar.component(.weekday, from: oneTimeDate)
            return CommitmentWeekdaySet.mask(for: Set([weekday]))
        }
    }

    private func update() {
        lastSavedAt = Date()
    }
}

@Observable
final class CommitmentReflectionViewModel {
    var state: ReflectionState = .followed
    var note = ""
    var errorMessage: String?

    private(set) var lastSavedAt: Date?
    private var existing: CommitmentReflection?

    func load(_ reflection: CommitmentReflection?) {
        existing = reflection
        state = reflection?.reflectionState ?? .followed
        note = reflection?.note ?? ""
        errorMessage = nil
    }

    func save(for commitment: Commitment, context: ModelContext) {
        let reflection = existing ?? CommitmentReflection(
            commitmentID: commitment.id,
            day: Calendar.current.startOfDay(for: Date())
        )
        reflection.reflectionState = state
        reflection.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if existing == nil {
            context.insert(reflection)
        }
        do {
            try context.save()
            errorMessage = nil
            update()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func update() {
        lastSavedAt = Date()
    }
}
