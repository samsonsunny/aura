import Foundation
import SwiftData

enum AuraSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Commitment.self, CommitmentReflection.self]
    }

    @Model
    final class Commitment {
        var id: UUID = UUID()
        var statement: String = ""
        var reason: String = ""
        var typeRaw: String = CommitmentType.personalGoal.rawValue
        var scheduleRaw: String = CommitmentSchedule.daily.rawValue
        var weekdayMask: Int = CommitmentWeekdaySet.all
        var startHour: Int?
        var startMinute: Int?
        var endHour: Int?
        var endMinute: Int?
        var oneTimeDate: Date?
        var reminderEnabled: Bool = false
        var reminderMinutesBefore: Int = 15
        var reflectionReminderEnabled: Bool = false
        var stateRaw: String = CommitmentState.active.rawValue
        var createdAt: Date = Date()
        var retiredAt: Date?

        init(
            id: UUID = UUID(),
            statement: String,
            reason: String = "",
            type: CommitmentType = .personalGoal,
            schedule: CommitmentSchedule = .daily,
            weekdayMask: Int = CommitmentWeekdaySet.all,
            startHour: Int? = nil,
            startMinute: Int? = nil,
            endHour: Int? = nil,
            endMinute: Int? = nil,
            oneTimeDate: Date? = nil,
            reminderEnabled: Bool = false,
            reminderMinutesBefore: Int = 15,
            reflectionReminderEnabled: Bool = false,
            state: CommitmentState = .active,
            createdAt: Date = Date(),
            retiredAt: Date? = nil
        ) {
            self.id = id
            self.statement = statement
            self.reason = reason
            typeRaw = type.rawValue
            scheduleRaw = schedule.rawValue
            self.weekdayMask = weekdayMask
            self.startHour = startHour
            self.startMinute = startMinute
            self.endHour = endHour
            self.endMinute = endMinute
            self.oneTimeDate = oneTimeDate
            self.reminderEnabled = reminderEnabled
            self.reminderMinutesBefore = reminderMinutesBefore
            self.reflectionReminderEnabled = reflectionReminderEnabled
            stateRaw = state.rawValue
            self.createdAt = createdAt
            self.retiredAt = retiredAt
        }
    }

    @Model
    final class CommitmentReflection {
        var id: UUID = UUID()
        var commitmentID: UUID = UUID()
        var day: Date = Date()
        var stateRaw: String = ReflectionState.followed.rawValue
        var note: String = ""
        var createdAt: Date = Date()

        init(
            id: UUID = UUID(),
            commitmentID: UUID,
            day: Date = Date(),
            state: ReflectionState = .followed,
            note: String = "",
            createdAt: Date = Date()
        ) {
            self.id = id
            self.commitmentID = commitmentID
            self.day = day
            stateRaw = state.rawValue
            self.note = note
            self.createdAt = createdAt
        }
    }
}

typealias Commitment = AuraSchemaV1.Commitment
typealias CommitmentReflection = AuraSchemaV1.CommitmentReflection
