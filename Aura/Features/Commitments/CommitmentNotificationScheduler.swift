import Foundation
import UserNotifications

final class CommitmentNotificationScheduler {
    static let shared = CommitmentNotificationScheduler()

    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "aura.commitment."
    private let schedulingHorizonInDays = 14
    private let maximumReminders = 56

    func requestAuthorization() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    func sync(commitments: [Commitment], reflections: [CommitmentReflection]) async {
        await requestAuthorization()
        await removeScheduledNotifications()

        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let active = commitments.filter { $0.state == .active }
        let reflectionsByDay = Dictionary(grouping: reflections) { reflection in
            calendar.startOfDay(for: reflection.day)
        }

        var requests: [UNNotificationRequest] = []

        for offset in 0..<schedulingHorizonInDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startOfToday) else { continue }
            let reflectedIDs = Set((reflectionsByDay[day] ?? []).map(\.commitmentID))

            for commitment in active {
                guard requests.count < maximumReminders else { break }
                guard commitment.reminderEnabled else { continue }
                guard !reflectedIDs.contains(commitment.id) else { continue }
                guard commitment.applies(on: day, calendar: calendar) else { continue }
                guard let request = reminderRequest(for: commitment, on: day, calendar: calendar) else { continue }
                requests.append(request)
            }
        }

        if requests.count < 64 {
            for offset in 0..<schedulingHorizonInDays {
                guard let day = calendar.date(byAdding: .day, value: offset, to: startOfToday) else { continue }
                let reflectedIDs = Set((reflectionsByDay[day] ?? []).map(\.commitmentID))
                let needsReflection = active.contains { commitment in
                    commitment.reflectionReminderEnabled
                        && commitment.applies(on: day, calendar: calendar)
                        && !reflectedIDs.contains(commitment.id)
                }
                guard needsReflection else { continue }
                guard let request = reflectionRequest(on: day, calendar: calendar) else { continue }
                requests.append(request)
                break
            }
        }

        for request in requests {
            try? await center.add(request)
        }
    }

    private func removeScheduledNotifications() async {
        let pending = await center.pendingNotificationRequests()
        let pendingIDs = pending.filter { $0.identifier.hasPrefix(identifierPrefix) }.map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: pendingIDs)

        let delivered = await center.deliveredNotifications()
        let deliveredIDs = delivered.filter { $0.request.identifier.hasPrefix(identifierPrefix) }.map(\.request.identifier)
        center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)
    }

    private func reminderRequest(
        for commitment: Commitment,
        on day: Date,
        calendar: Calendar
    ) -> UNNotificationRequest? {
        guard let start = commitment.startDate(on: day, calendar: calendar) else { return nil }
        let minutesBefore = max(0, min(commitment.reminderMinutesBefore, 240))
        let fireDate = minutesBefore == 0
            ? start
            : (calendar.date(byAdding: .minute, value: -minutesBefore, to: start) ?? start)
        guard fireDate > Date() else { return nil }

        let content = UNMutableNotificationContent()
        content.title = "Remember your commitment"
        content.body = commitment.statement

        let identifier = "\(identifierPrefix)\(commitment.id.uuidString).\(dayKey(day, calendar: calendar)).reminder"
        return UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger(for: fireDate, calendar: calendar)
        )
    }

    private func reflectionRequest(on day: Date, calendar: Calendar) -> UNNotificationRequest? {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        components.hour = 21
        components.minute = 30
        components.second = 0
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        guard let fireDate = calendar.date(from: components), fireDate > Date() else { return nil }

        let content = UNMutableNotificationContent()
        content.title = "Reflect on today"
        content.body = "Take a moment to revisit today's commitments."

        let identifier = "\(identifierPrefix)reflection.\(dayKey(day, calendar: calendar))"
        return UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger(for: fireDate, calendar: calendar)
        )
    }

    private func trigger(for date: Date, calendar: Calendar) -> UNCalendarNotificationTrigger {
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    private func dayKey(_ date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
