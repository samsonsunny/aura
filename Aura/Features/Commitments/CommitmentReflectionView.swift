import SwiftUI

struct CommitmentReflectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = CommitmentReflectionViewModel()

    let commitment: Commitment
    let existing: CommitmentReflection?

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
                    TextField("What happened?", text: $viewModel.note, axis: .vertical)
                        .font(EditorialStyle.body)
                        .textInputAutocapitalization(.sentences)
                    Text("This is for your awareness, not a judgement.")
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
