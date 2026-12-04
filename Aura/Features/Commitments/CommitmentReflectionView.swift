import SwiftUI

struct CommitmentReflectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = CommitmentReflectionViewModel()

    let commitment: Commitment
    let existing: CommitmentReflection?

    private var notePrompt: String {
        switch viewModel.state {
        case .followed:
            return "What helped this go well?"
        case .partiallyFollowed:
            return "What got in the way?"
        case .didNotFollow:
            return "What got in the way? (optional)"
        }
    }

    private var noteSupport: String {
        switch viewModel.state {
        case .followed:
            return "A small note can make it easier to repeat what worked."
        case .partiallyFollowed, .didNotFollow:
            return "This is for your awareness, not a judgement."
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(commitment.statement)
                        .font(EditorialStyle.headline)
                } header: {
                    Text("Commitment")
                }

                Section("How did it go?") {
                    Picker("Reflection", selection: $viewModel.state) {
                        ForEach(ReflectionState.allCases) { state in
                            Text(state.label).tag(state)
                        }
                    }
                    .pickerStyle(.inline)
                }

                Section("Optional note") {
                    TextField(notePrompt, text: $viewModel.note, axis: .vertical)
                        .font(EditorialStyle.body)
                        .textInputAutocapitalization(.sentences)
                    Text(noteSupport)
                        .font(EditorialStyle.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Reflect")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.save(for: commitment, context: modelContext)
                        if viewModel.errorMessage == nil {
                            dismiss()
                        }
                    }
                }
            }
            .onAppear { viewModel.load(existing) }
            .alert(
                "Couldn't Save",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { presented in
                        if !presented {
                            viewModel.errorMessage = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }
}
