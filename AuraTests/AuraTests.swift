import SwiftUI
import XCTest
@testable import Aura

final class AuraTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testRootViewIsAvailable() {
        XCTAssertNotNil(ContentView())
    }

    func testWeekdayMasksDistinguishWeekdaysAndWeekends() {
        XCTAssertEqual(CommitmentWeekdaySet.days(from: CommitmentWeekdaySet.weekdays), Set([2, 3, 4, 5, 6]))
        XCTAssertEqual(CommitmentWeekdaySet.days(from: CommitmentWeekdaySet.weekend), Set([1, 7]))
        XCTAssertTrue(CommitmentWeekdaySet.contains(2, in: CommitmentWeekdaySet.weekdays))
        XCTAssertFalse(CommitmentWeekdaySet.contains(1, in: CommitmentWeekdaySet.weekdays))
    }

    func testCommitmentAppliesOnlyOnScheduledDays() {
        let calendar = calendar
        let monday = date(year: 2026, month: 1, day: 5, calendar: calendar)
        let sunday = date(year: 2026, month: 1, day: 4, calendar: calendar)

        let weekdays = Commitment(
            statement: "Stop working after 6 PM.",
            schedule: .weekdays,
            weekdayMask: CommitmentWeekdaySet.weekdays
        )
        XCTAssertTrue(weekdays.applies(on: monday, calendar: calendar))
        XCTAssertFalse(weekdays.applies(on: sunday, calendar: calendar))

        let oneTime = Commitment(
            statement: "Call Mum.",
            schedule: .oneTime,
            oneTimeDate: date(year: 2026, month: 1, day: 7, calendar: calendar)
        )
        XCTAssertTrue(oneTime.applies(on: date(year: 2026, month: 1, day: 7, calendar: calendar), calendar: calendar))
        XCTAssertFalse(oneTime.applies(on: date(year: 2026, month: 1, day: 8, calendar: calendar), calendar: calendar))
    }

    func testDayStatusReflectsTimeAndReflection() {
        let calendar = calendar
        let day = date(year: 2026, month: 1, day: 5, calendar: calendar)
        let commitment = Commitment(
            statement: "Wake up at 7 AM.",
            schedule: .daily,
            startHour: 7,
            startMinute: 0
        )
        let before = date(year: 2026, month: 1, day: 5, hour: 6, minute: 45, calendar: calendar)
        let after = date(year: 2026, month: 1, day: 5, hour: 7, minute: 15, calendar: calendar)

        XCTAssertEqual(commitment.dayStatus(on: day, now: before, reflection: nil, calendar: calendar), .upcoming)
        XCTAssertEqual(commitment.dayStatus(on: day, now: after, reflection: nil, calendar: calendar), .due)

        let reflection = CommitmentReflection(
            commitmentID: commitment.id,
            day: day,
            state: .followed
        )
        XCTAssertEqual(commitment.dayStatus(on: day, now: after, reflection: reflection, calendar: calendar), .followed)
    }

    func testNextApplicableDateSkipsElapsedTime() {
        let calendar = calendar
        let commitment = Commitment(
            statement: "Walk for 30 minutes.",
            schedule: .daily,
            startHour: 9,
            startMinute: 0
        )
        let now = date(year: 2026, month: 1, day: 5, hour: 10, minute: 0, calendar: calendar)

        let next = commitment.nextApplicableDate(after: now, calendar: calendar)
        let components = next.map { calendar.dateComponents([.year, .month, .day, .hour, .minute], from: $0) }
        XCTAssertEqual(components?.year, 2026)
        XCTAssertEqual(components?.month, 1)
        XCTAssertEqual(components?.day, 6)
        XCTAssertEqual(components?.hour, 9)
        XCTAssertEqual(components?.minute, 0)
    }

    func testFollowThroughCountsRecentDaysAndUnreflectedToday() {
        let calendar = calendar
        let now = date(year: 2026, month: 1, day: 5, hour: 12, minute: 0, calendar: calendar)
        let commitment = Commitment(
            statement: "Read a chapter.",
            schedule: .daily,
            createdAt: date(year: 2026, month: 1, day: 1, calendar: calendar)
        )
        let reflections = [
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 1, calendar: calendar), state: .followed, calendar: calendar),
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 2, calendar: calendar), state: .followed, calendar: calendar),
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 3, calendar: calendar), state: .partiallyFollowed, calendar: calendar),
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 4, calendar: calendar), state: .followed, calendar: calendar)
        ]

        let summary = commitment.followThrough(reflections: reflections, now: now, calendar: calendar)

        XCTAssertEqual(summary.scheduledDays, 5)
        XCTAssertEqual(summary.followedDays, 3)
        XCTAssertEqual(summary.partialDays, 1)
        XCTAssertEqual(summary.missedDays, 0)
        XCTAssertEqual(summary.streak, 4)
    }

    func testFollowThroughStreakBreaksOnMissedDay() {
        let calendar = calendar
        let now = date(year: 2026, month: 1, day: 5, hour: 12, minute: 0, calendar: calendar)
        let commitment = Commitment(
            statement: "Practice the piano.",
            schedule: .daily,
            createdAt: date(year: 2026, month: 1, day: 1, calendar: calendar)
        )
        let reflections = [
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 2, calendar: calendar), state: .followed, calendar: calendar),
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 3, calendar: calendar), state: .didNotFollow, calendar: calendar),
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 4, calendar: calendar), state: .followed, calendar: calendar)
        ]

        let summary = commitment.followThrough(reflections: reflections, now: now, calendar: calendar)

        XCTAssertEqual(summary.streak, 1)
        XCTAssertEqual(summary.missedDays, 1)
    }

    func testFollowThroughIgnoresDaysBeforeCreationAndUnscheduleDays() {
        let calendar = calendar
        let now = date(year: 2026, month: 1, day: 5, hour: 12, minute: 0, calendar: calendar)
        let commitment = Commitment(
            statement: "Clear the inbox.",
            schedule: .weekdays,
            weekdayMask: CommitmentWeekdaySet.weekdays,
            createdAt: date(year: 2026, month: 1, day: 2, calendar: calendar)
        )
        let reflections = [
            reflection(commitment: commitment, day: date(year: 2026, month: 1, day: 2, calendar: calendar), state: .followed, calendar: calendar)
        ]

        let summary = commitment.followThrough(reflections: reflections, now: now, calendar: calendar)

        XCTAssertEqual(summary.scheduledDays, 2)
        XCTAssertEqual(summary.followedDays, 1)
        XCTAssertEqual(summary.streak, 1)
    }

    private func reflection(
        commitment: Commitment,
        day: Date,
        state: ReflectionState,
        calendar: Calendar
    ) -> CommitmentReflection {
        CommitmentReflection(
            commitmentID: commitment.id,
            day: calendar.startOfDay(for: day),
            state: state
        )
    }

    private func date(
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 0,
        minute: Int = 0,
        calendar: Calendar
    ) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        return calendar.date(from: components)!
    }
}
