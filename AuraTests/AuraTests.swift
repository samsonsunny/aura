import SwiftData
import XCTest
@testable import Aura

final class AuraTests: XCTestCase {
    private func makeContext() throws -> ModelContext {
        let schema = Schema(versionedSchema: AuraSchemaV1.self)
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: configuration)
        return ModelContext(container)
    }

    func testAddItemTrimsTitleAndSetsTodayDueDate() throws {
        let context = try makeContext()
        let viewModel = TodayViewModel()
        viewModel.draftTitle = "  Review budget  "

        XCTAssertTrue(viewModel.addItem(modelContext: context))

        let items = try context.fetch(FetchDescriptor<AuraItem>())
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.title, "Review budget")
        XCTAssertFalse(items.first?.isCompleted ?? true)

        let bounds = TodayViewModel.dayBounds()
        XCTAssertGreaterThanOrEqual(items.first?.dueDate ?? .distantPast, bounds.start)
        XCTAssertLessThan(items.first?.dueDate ?? .distantFuture, bounds.end)

        XCTAssertEqual(viewModel.draftTitle, "")
        XCTAssertNil(viewModel.validationMessage)
    }

    func testEmptyDraftIsRejected() throws {
        let context = try makeContext()
        let viewModel = TodayViewModel()
        viewModel.draftTitle = ""

        XCTAssertFalse(viewModel.addItem(modelContext: context))
        XCTAssertNotNil(viewModel.validationMessage)
        XCTAssertEqual(viewModel.draftTitle, "")
        XCTAssertTrue(try context.fetch(FetchDescriptor<AuraItem>()).isEmpty)
    }

    func testWhitespaceOnlyDraftIsRejected() throws {
        let context = try makeContext()
        let viewModel = TodayViewModel()
        viewModel.draftTitle = "   "

        XCTAssertFalse(viewModel.addItem(modelContext: context))
        XCTAssertNotNil(viewModel.validationMessage)
        XCTAssertEqual(viewModel.draftTitle, "   ")
        XCTAssertTrue(try context.fetch(FetchDescriptor<AuraItem>()).isEmpty)
    }

    func testToggleCompletionPersists() throws {
        let context = try makeContext()
        let item = AuraItem(title: "Call Sam", dueDate: TodayViewModel.dayBounds().start)
        context.insert(item)
        try context.save()

        let viewModel = TodayViewModel()
        viewModel.toggleCompletion(item, modelContext: context)

        XCTAssertTrue(item.isCompleted)
        let stored = try context.fetch(FetchDescriptor<AuraItem>()).first
        XCTAssertTrue(stored?.isCompleted ?? false)
        XCTAssertNil(viewModel.validationMessage)
    }

    func testOnlyItemsDueTodayMatchTodayFilter() throws {
        let bounds = TodayViewModel.dayBounds()
        let today = AuraItem(title: "Today", dueDate: bounds.start)
        let tomorrow = AuraItem(title: "Tomorrow", dueDate: bounds.end)
        let undated = AuraItem(title: "Undated")

        XCTAssertTrue(TodayViewModel.isDueToday(today, in: bounds))
        XCTAssertFalse(TodayViewModel.isDueToday(tomorrow, in: bounds))
        XCTAssertFalse(TodayViewModel.isDueToday(undated, in: bounds))
    }
}
