import SwiftUI

struct CommitmentEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = CommitmentEditorViewModel()

    let commitment: Commitment?

    var body: some View {
        NavigationStack {
            Form {
                Section("The promise") {
                    TextField("I will stop working after 6 PM.", text: $viewModel.statement, axis: .vertical)
                        .font(EditorialStyle.body)
                        .textInputAutocapitalization(.sentences)
                    TextField("Why does this matter to me?", text: $viewModel.reason, axis: .vertical)
                        .font(EditorialStyle.caption)
                        .textInputAutocapitalization(.sentences)
                }

                Section("Kind of commitment") {
                    Picker("Type", selection: $viewModel.type) {
                        ForEach(CommitmentType.allCases) { type in
                            Text(type.label).tag(type)
                        }
                    }
                }

                Section("Schedule") {
                    Picker("Repeats", selection: $viewModel.schedule) {
                        ForEach(CommitmentSchedule.allCases) { schedule in
                            Text(schedule.label).tag(schedule)
                        }
                    }

                    if viewModel.schedule == .custom {
                        HStack(spacing: 6) {
                            ForEach(CommitmentWeekday.allCases) { weekday in
                                Button {
                                    if viewModel.selectedWeekdays.contains(weekday.rawValue) {
                                        viewModel.selectedWeekdays.remove(weekday.rawValue)
                                    } else {
                                        viewModel.selectedWeekdays.insert(weekday.rawValue)
                                    }
                                } label: {
                                    Text(weekday.label)
                                        .font(EditorialStyle.caption)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                        .background(
                                            viewModel.selectedWeekdays.contains(weekday.rawValue)
                                                ? Color.accentColor.opacity(0.12)
                                                : Color.clear
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if viewModel.schedule == .oneTime {
                        DatePicker("Date", selection: $viewModel.oneTimeDate, displayedComponents: .date)
                    }

                    Toggle("Add a time", isOn: $viewModel.hasTime)
                    if viewModel.hasTime {
                        DatePicker("Time", selection: $viewModel.startTime, displayedComponents: .hourAndMinute)
                        Toggle("Add a time window", isOn: $viewModel.hasTimeWindow)
                        if viewModel.hasTimeWindow {
                            DatePicker("Ends", selection: $viewModel.endTime, displayedComponents: .hourAndMinute)
                        }
                    }
                }

                Section("Reminders") {
                    Toggle("Remind me beforehand", isOn: $viewModel.reminderEnabled)
                        .disabled(!viewModel.hasTime)
                    if viewModel.hasTime && viewModel.reminderEnabled {
                        Picker("When", selection: $viewModel.reminderMinutesBefore) {
                            Text("At the time").tag(0)
                            Text("5 minutes before").tag(5)
                            Text("10 minutes before").tag(10)
                            Text("15 minutes before").tag(15)
                            Text("30 minutes before").tag(30)
                            Text("45 minutes before").tag(45)
                            Text("1 hour before").tag(60)
                        }
                    }
                    Toggle("Evening reflection reminder", isOn: $viewModel.reflectionReminderEnabled)
                }

                if let validationMessage = viewModel.validationMessage {
                    Section {
                        Text(validationMessage)
                            .font(EditorialStyle.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.save(context: modelContext)
                        if viewModel.errorMessage == nil {
                            dismiss()
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .onAppear { viewModel.load(commitment) }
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
