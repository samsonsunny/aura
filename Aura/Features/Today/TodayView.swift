import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<Commitment> { $0.stateRaw == "active" },
        sort: \Commitment.createdAt,
        order: .reverse
    ) private var commitments: [Commitment]
    @Query(sort: \CommitmentReflection.createdAt, order: .reverse) private var reflections: [CommitmentReflection]
    @State private var actions = CommitmentActions()
    @State private var showingCommitments = false
    @State private var reflecting: Commitment?

    private var today: [Commitment] {
        commitments.filter { $0.applies(on: Date()) }.sorted { lhs, rhs in
            timeSortValue(lhs) < timeSortValue(rhs)
        }
    }

    private var nextCommitment: Commitment? {
        guard today.count > 1 else { return nil }
        let candidates = today.filter { status(for: $0) == .upcoming || status(for: $0) == .due }
        return candidates.min { timeSortValue($0) < timeSortValue($1) }
    }

    var body: some View {
        NavigationStack {
            List {
                if let nextCommitment {
                    Section("Next") {
                        NavigationLink {
                            CommitmentDetailView(commitment: nextCommitment)
                        } label: {
                            CommitmentRow(commitment: nextCommitment, status: status(for: nextCommitment))
                        }
                        .listRowBackground(Color.accentColor.opacity(0.06))
                    }
                }

                Section("Today's commitments") {
                    ForEach(today, id: \.persistentModelID) { commitment in
                        VStack(alignment: .leading, spacing: 8) {
                            NavigationLink {
                                CommitmentDetailView(commitment: commitment)
                            } label: {
                                CommitmentRow(commitment: commitment, status: status(for: commitment))
                            }
                            Button("Reflect") {
                                reflecting = commitment
                            }
                            .font(EditorialStyle.caption)
                        }
                    }
                }

                if today.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Nothing needs your attention today.")
                            .font(EditorialStyle.headline)
                        Text("Your active commitments will appear here on the days they matter.")
                            .font(EditorialStyle.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCommitments = true
                    } label: {
                        Label("Commitments", systemImage: "list.bullet")
                    }
                }
            }
            .sheet(isPresented: $showingCommitments) {
                CommitmentsView()
            }
            .sheet(item: $reflecting) { commitment in
                CommitmentReflectionView(
                    commitment: commitment,
                    existing: todayReflection(for: commitment)
                )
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
            .onChange(of: reflections.map(\.id)) {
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

    private func status(for commitment: Commitment) -> CommitmentDayStatus? {
        guard commitment.applies(on: Date()) else { return nil }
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
