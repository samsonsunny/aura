import Foundation
import Observation
import SwiftData

@Observable
final class TodayViewModel {
    var draftTitle = ""
    var validationMessage: String?

    var startOfToday: Date {
        Self.dayBounds().start
    }

    var endOfToday: Date {
        Self.dayBounds().end
    }

    static func dayBounds(for date: Date = Date(), calendar: Calendar = .current) -> (start: Date, end: Date) {
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        return (start, end)
    }

    static func isDueToday(_ item: AuraItem, in bounds: (start: Date, end: Date)) -> Bool {
        guard let dueDate = item.dueDate else { return false }
        return dueDate >= bounds.start && dueDate < bounds.end
    }

    @discardableResult
    func addItem(modelContext: ModelContext) -> Bool {
        let title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            validationMessage = "Enter something to capture."
            return false
        }

        let item = AuraItem(title: title, dueDate: startOfToday)
        modelContext.insert(item)

        do {
            try modelContext.save()
            update()
            draftTitle = ""
            return true
        } catch {
            validationMessage = "Could not save. Try again."
            return false
        }
    }

    func toggleCompletion(_ item: AuraItem, modelContext: ModelContext) {
        let completed = !item.isCompleted
        item.isCompleted = completed

        do {
            try modelContext.save()
            update()
        } catch {
            item.isCompleted = !completed
            validationMessage = "Could not update. Try again."
        }
    }

    private func update() {
        validationMessage = nil
    }
}
