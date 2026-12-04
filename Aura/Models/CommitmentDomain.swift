import Foundation

enum CommitmentType: String, CaseIterable, Identifiable {
    case timeBoundary = "time_boundary"
    case dailyBehavior = "daily_behavior"
    case personalGoal = "personal_goal"
    case restriction = "restriction"
    case recurringAction = "recurring_action"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .timeBoundary: return "Time boundary"
        case .dailyBehavior: return "Daily behaviour"
        case .personalGoal: return "Personal goal"
        case .restriction: return "Restriction"
        case .recurringAction: return "Recurring action"
        }
    }
}

enum CommitmentSchedule: String, CaseIterable, Identifiable {
    case daily
    case weekdays
    case weekends
    case custom = "custom"
    case oneTime = "one_time"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .daily: return "Daily"
        case .weekdays: return "Weekdays"
        case .weekends: return "Weekends"
        case .custom: return "Custom days"
        case .oneTime: return "One time"
        }
    }
}

enum CommitmentState: String, CaseIterable, Identifiable {
    case active
    case paused
    case retired

    var id: String { rawValue }

    var label: String {
        switch self {
        case .active: return "Active"
        case .paused: return "Paused"
        case .retired: return "Retired"
        }
    }
}

enum ReflectionState: String, CaseIterable, Identifiable {
    case followed
    case partiallyFollowed = "partially_followed"
    case didNotFollow = "did_not_follow"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .followed: return "Followed"
        case .partiallyFollowed: return "Partly followed"
        case .didNotFollow: return "Didn't follow"
        }
    }
}

enum CommitmentDayStatus: String, Identifiable {
    case upcoming
    case due
    case followed
    case partiallyFollowed
    case didNotFollow

    var id: String { rawValue }

    var label: String {
        switch self {
        case .upcoming: return "Upcoming today"
        case .due: return "Due today"
        case .followed: return "Followed today"
        case .partiallyFollowed: return "Partly followed today"
        case .didNotFollow: return "Not followed today"
        }
    }
}

enum CommitmentWeekday: Int, CaseIterable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .sunday: return "Sun"
        case .monday: return "Mon"
        case .tuesday: return "Tue"
        case .wednesday: return "Wed"
        case .thursday: return "Thu"
        case .friday: return "Fri"
        case .saturday: return "Sat"
        }
    }
}

enum CommitmentWeekdaySet {
    static let all = mask(for: Set(CommitmentWeekday.allCases.map(\.rawValue)))
    static let weekdays = mask(for: Set([2, 3, 4, 5, 6]))
    static let weekend = mask(for: Set([1, 7]))

    static func mask(for days: Set<Int>) -> Int {
        days.reduce(0) { $0 | (1 << ($1 - 1)) }
    }

    static func days(from mask: Int) -> Set<Int> {
        Set((1...7).filter { mask & (1 << ($0 - 1)) != 0 })
    }

    static func contains(_ weekday: Int, in mask: Int) -> Bool {
        guard (1...7).contains(weekday) else { return false }
        return mask & (1 << (weekday - 1)) != 0
    }
}

struct CommitmentFollowThrough: Equatable {
    let windowInDays: Int
    var scheduledDays = 0
    var followedDays = 0
    var partialDays = 0
    var missedDays = 0
    var streak = 0

    var hasSchedule: Bool { scheduledDays > 0 }
}

func commitmentTimeString(hour: Int, minute: Int) -> String {
    var components = DateComponents()
    components.hour = hour
    components.minute = minute
    guard let date = Calendar.current.date(from: components) else {
        return String(format: "%d:%02d", hour, minute)
    }
    let formatter = DateFormatter()
    formatter.timeStyle = .short
    return formatter.string(from: date)
}

extension Commitment {
    var commitmentType: CommitmentType {
        get { CommitmentType(rawValue: typeRaw) ?? .personalGoal }
        set { typeRaw = newValue.rawValue }
    }

    var schedule: CommitmentSchedule {
        get { CommitmentSchedule(rawValue: scheduleRaw) ?? .daily }
        set { scheduleRaw = newValue.rawValue }
    }

    var state: CommitmentState {
        get { CommitmentState(rawValue: stateRaw) ?? .active }
        set { stateRaw = newValue.rawValue }
    }

    var hasTime: Bool {
        startHour != nil && startMinute != nil
    }

    var hasTimeWindow: Bool {
        endHour != nil && endMinute != nil
    }

    var timeSummary: String? {
        guard let startHour, let startMinute else { return nil }
        let start = commitmentTimeString(hour: startHour, minute: startMinute)
        guard let endHour, let endMinute else { return start }
        return "\(start) – \(commitmentTimeString(hour: endHour, minute: endMinute))"
    }

    var scheduleSummary: String {
        switch schedule {
        case .daily:
            return "Daily"
        case .weekdays:
            return "Weekdays"
        case .weekends:
            return "Weekends"
        case .custom:
            let days = CommitmentWeekdaySet.days(from: weekdayMask).sorted()
            guard !days.isEmpty else { return "Choose days" }
            return days.compactMap { CommitmentWeekday(rawValue: $0)?.label }.joined(separator: ", ")
        case .oneTime:
            guard let oneTimeDate else { return "One time" }
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            return formatter.string(from: oneTimeDate)
        }
    }

    var scheduleAndTimeSummary: String {
        guard let timeSummary else { return scheduleSummary }
        return "\(scheduleSummary) · \(timeSummary)"
    }

    func applies(on date: Date, calendar: Calendar = .current) -> Bool {
        switch schedule {
        case .oneTime:
            guard let oneTimeDate else { return false }
            return calendar.isDate(oneTimeDate, inSameDayAs: date)
        default:
            let weekday = calendar.component(.weekday, from: date)
            return CommitmentWeekdaySet.contains(weekday, in: weekdayMask)
        }
    }

    func startDate(on date: Date, calendar: Calendar = .current) -> Date? {
        guard let startHour, let startMinute else { return nil }
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = startHour
        components.minute = startMinute
        components.second = 0
        return calendar.date(from: components)
    }

    func nextApplicableDate(
        after date: Date = Date(),
        calendar: Calendar = .current,
        within days: Int = 7
    ) -> Date? {
        if schedule == .oneTime {
            guard let oneTimeDate, oneTimeDate > date else { return nil }
            let startOfToday = calendar.startOfDay(for: date)
            let lastDay = calendar.date(byAdding: .day, value: days + 1, to: startOfToday) ?? date
            return oneTimeDate < lastDay ? oneTimeDate : nil
        }

        let startOfToday = calendar.startOfDay(for: date)
        for offset in 0...days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startOfToday) else { continue }
            guard applies(on: day, calendar: calendar) else { continue }
            if offset == 0 {
                guard let start = startDate(on: day, calendar: calendar), start > date else { continue }
                return start
            }
            return startDate(on: day, calendar: calendar) ?? day
        }
        return nil
    }

    func dayStatus(
        on date: Date = Date(),
        now: Date = Date(),
        reflection: CommitmentReflection?,
        calendar: Calendar = .current
    ) -> CommitmentDayStatus {
        if let reflection {
            switch reflection.reflectionState {
            case .followed: return .followed
            case .partiallyFollowed: return .partiallyFollowed
            case .didNotFollow: return .didNotFollow
            }
        }
        guard let start = startDate(on: date, calendar: calendar), start > now else {
            return .due
        }
        return .upcoming
    }

    func followThrough(
        reflections: [CommitmentReflection],
        now: Date = Date(),
        windowInDays: Int = 30,
        calendar: Calendar = .current
    ) -> CommitmentFollowThrough {
        let window = max(windowInDays, 1)
        let startOfToday = calendar.startOfDay(for: now)
        let createdDay = calendar.startOfDay(for: createdAt)
        let windowStart = calendar.date(byAdding: .day, value: -(window - 1), to: startOfToday) ?? startOfToday
        let rangeStart = max(windowStart, createdDay)

        var latestReflectionByDay: [Date: CommitmentReflection] = [:]
        for reflection in reflections where reflection.commitmentID == id {
            let day = calendar.startOfDay(for: reflection.day)
            if let existing = latestReflectionByDay[day], existing.createdAt >= reflection.createdAt {
                continue
            }
            latestReflectionByDay[day] = reflection
        }

        var summary = CommitmentFollowThrough(windowInDays: window)

        var day = rangeStart
        while day <= startOfToday {
            if applies(on: day, calendar: calendar) {
                summary.scheduledDays += 1
                switch latestReflectionByDay[day]?.reflectionState {
                case .followed:
                    summary.followedDays += 1
                case .partiallyFollowed:
                    summary.partialDays += 1
                case .didNotFollow:
                    summary.missedDays += 1
                case nil:
                    break
                }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }

        var cursor = startOfToday
        if cursor > createdDay,
           applies(on: cursor, calendar: calendar),
           latestReflectionByDay[cursor] == nil {
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }

        streakLoop: while cursor >= createdDay {
            if applies(on: cursor, calendar: calendar) {
                guard let reflection = latestReflectionByDay[cursor] else { break }
                switch reflection.reflectionState {
                case .followed, .partiallyFollowed:
                    summary.streak += 1
                case .didNotFollow:
                    break streakLoop
                }
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }

        return summary
    }
}

extension CommitmentReflection {
    var reflectionState: ReflectionState {
        get { ReflectionState(rawValue: stateRaw) ?? .followed }
        set { stateRaw = newValue.rawValue }
    }
}
