import SwiftData
import SwiftUI

struct CommitmentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Commitment.createdAt, order: .reverse) private var commitments: [Commitment]
    @Query(sort: \CommitmentReflection.createdAt, order: .reverse) private var reflections: [CommitmentReflection]
    @State private var actions = CommitmentActions()
    @State private var showingEditor = false

    private var active: [Commitment] {
        commitments.filter { $0.state == .active }
    }

    private var today: [Commitment] {
        active.filter { $0.applies(on: Date()) }.sorted { lhs, rhs in
            timeSortValue(lhs) < timeSortValue(rhs)
        }
    }

    private var upcoming: [Commitment] {
        let todayIDs = Set(today.map(\.id))
        return active
            .filter { !todayIDs.contains($0.id) && $0.nextApplicableDate() != nil }
            .sorted { lhs, rhs in
                (lhs.nextApplicableDate() ?? Date.distantFuture)
                    < (rhs.nextApplicableDate() ?? Date.distantFuture)
            }
    }

    private var paused: [Commitment] {
        commitments.filter { $0.state == .paused }
    }

    private var retired: [Commitment] {
        commitments.filter { $0.state == .retired }
    }

    var body: some View {
        NavigationStack {
            List {
                section("Active", active)
                section("Relevant today", today)
                section("Upcoming", upcoming)
                section("Paused", paused)
                section("Retired", retired)

                if commitments.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Say it. Remember it. Stick to it.")
                            .font(EditorialStyle.headline)
                        Text("Add a commitment when you decide something matters to you.")
                            .font(EditorialStyle.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("Commitments")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingEditor = true
                    } label: {
                        Label("New Commitment", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingEditor, onDismiss: {
                actions.syncNotifications(commitments: commitments, reflections: reflections)
            }) {
                CommitmentEditorView(commitment: nil)
            }
            .onAppear {
                actions.syncNotifications(commitments: commitments, reflections: reflections)
            }
            .onChange(of: actions.lastSavedAt) {
                actions.syncNotifications(commitments: commitments, reflections: reflections)
            }
            .onChange(of: commitments.map(\.id)) {
                actions.syncNotifications(commitments: commitments, reflections: reflections)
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
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [Commitment]) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items, id: \.persistentModelID) { commitment in
                    row(for: commitment)
                }
            } header: {
                Text("\(title) (\(items.count))")
                    .font(EditorialStyle.sectionTitle)
            }
        }
    }

    @ViewBuilder
    private func row(for commitment: Commitment) -> some View {
        NavigationLink {
            CommitmentDetailView(commitment: commitment)
        } label: {
            CommitmentRow(
                commitment: commitment,
                status: status(for: commitment),
                followThrough: commitment.state == .active
                    ? commitment.followThrough(reflections: reflections)
                    : nil
            )
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if commitment.state == .active {
                Button("Pause") {
                    actions.setState(.paused, for: commitment, context: modelContext)
                }
            }
            if commitment.state == .paused {
                Button("Resume") {
                    actions.setState(.active, for: commitment, context: modelContext)
                }
            }
            if commitment.state != .retired {
                Button("Retire", role: .destructive) {
                    actions.setState(.retired, for: commitment, context: modelContext)
                }
            }
        }
    }

    private func status(for commitment: Commitment) -> CommitmentDayStatus? {
        guard commitment.state == .active, commitment.applies(on: Date()) else { return nil }
        return commitment.dayStatus(reflection: todayReflection(for: commitment))
    }

    private func todayReflection(for commitment: Commitment) -> CommitmentReflection? {
        reflections.first {
            $0.commitmentID == commitment.id && Calendar.current.isDate($0.day, inSameDayAs: Date())
        }
    }

    private func timeSortValue(_ commitment: Commitment) -> Date {
        commitment.startDate(on: Date()) ?? Date.distantFuture
    }
}

struct CommitmentRow: View {
    let commitment: Commitment
    let status: CommitmentDayStatus?
    var followThrough: CommitmentFollowThrough? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(commitment.statement)
                .font(EditorialStyle.body)
            Text(secondaryText)
                .font(EditorialStyle.caption)
                .foregroundStyle(.secondary)
            if !commitment.reason.isEmpty {
                Text(commitment.reason)
                    .font(EditorialStyle.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if let followThrough, followThrough.streak > 1 {
                Text("\(followThrough.streak)-day streak")
                    .font(EditorialStyle.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var secondaryText: String {
        if let status {
            return status.label
        }
        if commitment.state != .active {
            return commitment.state.label
        }
        return commitment.scheduleAndTimeSummary
    }
}
