import SwiftData
import SwiftUI

struct LogVisitView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var form = VisitViewModel()
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Shop name") {
                    TextField("Shop name", text: $form.shop)
                        .textInputAutocapitalization(.words)
                }
                Section("Outcome") {
                    ForEach(Outcome.allCases, id: \.self) { outcome in
                        Button {
                            form.outcome = outcome
                        } label: {
                            HStack {
                                Text(outcome.rawValue).foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: form.outcome == outcome ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(form.outcome == outcome ? Color.indigo : .secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(form.outcome == outcome ? .isSelected : [])
                    }
                }
                Section("Note (optional)") {
                    TextField("Add a note", text: $form.note, axis: .vertical).lineLimit(2...5)
                }
            }
            .navigationTitle("Log Visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try form.save(in: context)
                            dismiss()
                        } catch {
                            saveFailed = true
                        }
                    }
                    .disabled(form.name.isEmpty || form.outcome == nil)
                }
            }
            .alert("Visit wasn’t saved", isPresented: $saveFailed) {
                Button("OK") {}
            } message: {
                Text("Check available storage and try again. Your entries are still here.")
            }
        }
    }
}
