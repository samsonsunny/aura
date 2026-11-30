import SwiftData
import SwiftUI

struct CommitmentDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var reflections: [CommitmentReflection]
    @State private var actions = CommitmentActions()
    @State private var showingEditor = false
    @State private var showingReflection = false

    let commitment: Commitment

    init(commitment: Commitment) {
        self.commitment = commitment
        let commitmentID = commitment.id
        _reflections = Query(
            filter: #Predicate { (reflection: CommitmentReflection) in
                reflection.commitmentID == commitmentID
            },
            sort: \CommitmentReflection.day,
            order: .reverse
        )
    }

    private var todayReflection: CommitmentReflection? {
        reflections.first { Calendar.current.isDate($0.day, inSameDayAs: Date()) }
    }

    private var reminderSummary: String {
        var parts: [String] = []
        if commitment.reminderEnabled, commitment.timeSummary != nil {
            let minutes = commitment.reminderMinutesBefore
            parts.append(minutes == 0 ? "At the time" : "\(minutes) minutes before")
        }
        if commitment.reflectionReminderEnabled {
            parts.append("Evening reflection")
        }
        return parts.isEmpty ? "None" : parts.joined(separator: ", ")
    }

    var body: some View {
        List {
            Section {
                Text(commitment.statement)
                    .font(EditorialStyle.headline)
                if !commitment.reason.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Why it matters")
                            .font(EditorialStyle.caption)
                            .foregroundStyle(.secondary)
                        Text(commitment.reason)
                            .font(EditorialStyle.body)
                    }
                }
            } header: {
                Text("Commitment")
            }

            Section("Plan") {
                LabeledContent("Type", value: commitment.commitmentType.label)
                LabeledContent("Schedule", value: commitment.scheduleAndTimeSummary)
                LabeledContent("Reminders", value: reminderSummary)
            }

            Section("Status") {
                LabeledContent("State", value: commitment.state.label)
                if commitment.state == .active && commitment.applies(on: Date()) {
                    LabeledContent(
                        "Today",
                        value: commitment.dayStatus(reflection: todayReflection).label
                    )
                }
                Picker(
                    "State",
                    selection: Binding(
                        get: { commitment.state },
                        set: { state in
                            actions.setState(state, for: commitment, context: modelContext)
                        }
                    )
                ) {
                    ForEach(CommitmentState.allCases) { state in
                        Text(state.label).tag(state)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Reflection") {
                Button(todayReflection == nil ? "Reflect on today" : "Edit today's reflection") {
                    showingReflection = true
                }
                ForEach(reflections.prefix(10), id: \.persistentModelID) { reflection in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(reflection.reflectionState.label)
                                .font(EditorialStyle.body)
                            Spacer()
                            Text(dateString(reflection.day))
                                .font(EditorialStyle.caption)
                                .foregroundStyle(.secondary)
                        }
                        if !reflection.note.isEmpty {
                            Text(reflection.note)
                                .font(EditorialStyle.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Commitment")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showingEditor = true }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if commitment.state != .active {
                        Button("Resume") {
                            actions.setState(.active, for: commitment, context: modelContext)
                        }
                    }
                    if commitment.state != .paused {
                        Button("Pause") {
                            actions.setState(.paused, for: commitment, context: modelContext)
                        }
                    }
                    if commitment.state != .retired {
                        Button("Retire", role: .destructive) {
                            actions.setState(.retired, for: commitment, context: modelContext)
                        }
                    }
                } label: {
                    Label("Actions", systemImage: "ellipsis")
                }
            }
        }
        .sheet(isPresented: $showingEditor, onDismiss: {
            actions.syncNotifications(commitments: [commitment], reflections: reflections)
        }) {
            CommitmentEditorView(commitment: commitment)
        }
        .sheet(isPresented: $showingReflection) {
            CommitmentReflectionView(commitment: commitment, existing: todayReflection)
        }
        .onAppear {
            actions.syncNotifications(commitments: [commitment], reflections: reflections)
        }
        .onChange(of: actions.lastSavedAt) {
            actions.syncNotifications(commitments: [commitment], reflections: reflections)
        }
        .alert(
            "Couldn't Update",
            isPresented: Binding(
                get: { actions.errorMessage != nil },
                set: { presented in
                    if !presented {
                        actions.errorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(actions.errorMessage ?? "")
        }
    }

    private func dateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}
