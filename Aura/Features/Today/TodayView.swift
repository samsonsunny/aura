import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = TodayViewModel()
    @Query private var items: [AuraItem]

    init() {
        let bounds = TodayViewModel.dayBounds()
        let start = bounds.start
        let end = bounds.end
        _items = Query(
            filter: #Predicate<AuraItem> { item in
                item.dueDate != nil && item.dueDate! >= start && item.dueDate! < end
            },
            sort: [SortDescriptor(\AuraItem.createdAt, order: .forward)]
        )
    }

    private var activeItems: [AuraItem] {
        items.filter { !$0.isCompleted }
    }

    private var completedItems: [AuraItem] {
        items.filter { $0.isCompleted }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Quick Capture") {
                    TextField("What needs your attention today?", text: $viewModel.draftTitle)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit {
                            viewModel.addItem(modelContext: modelContext)
                        }

                    if let message = viewModel.validationMessage {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section("Today") {
                    if activeItems.isEmpty {
                        Text("Nothing due today.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(activeItems) { item in
                            itemRow(item)
                        }
                    }
                }

                if !completedItems.isEmpty {
                    Section("Completed") {
                        ForEach(completedItems) { item in
                            itemRow(item)
                        }
                    }
                }
            }
            .navigationTitle("Today")
        }
    }

    private func itemRow(_ item: AuraItem) -> some View {
        Button {
            viewModel.toggleCompletion(item, modelContext: modelContext)
        } label: {
            HStack {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                Text(item.title)
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)
            }
        }
        .buttonStyle(.plain)
    }
}
