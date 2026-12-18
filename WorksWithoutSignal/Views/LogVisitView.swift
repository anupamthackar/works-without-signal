import PhotosUI
import SwiftData
import SwiftUI

struct LogVisitView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var form = VisitViewModel()
    @State private var selection: PhotosPickerItem?
    @State private var photoFailed = false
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
                Section("Shop-front photo (optional)") {
                    if selection != nil {
                        HStack {
                            ProgressView("Preparing photo…")
                            Spacer()
                            Button("Cancel") { selection = nil }
                        }
                    } else {
                        let title = form.photo == nil ? "Add Photo" : "Replace Photo"
                        HStack {
                            PhotosPicker(selection: $selection, matching: .images) {
                                Label(title, systemImage: "photo")
                            }
                            if form.photo != nil {
                                Spacer()
                                Button("Remove", role: .destructive) { form.photo = nil }
                                    .accessibilityLabel("Remove Photo")
                            }
                        }
                        .buttonStyle(.borderless)
                    }
                    if let data = form.photo, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: 180)
                            .accessibilityLabel("Selected shop-front photo")
                    }
                    if photoFailed {
                        Text("Couldn’t load this photo. Choose an image stored on this device or save without changing the photo.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .task(id: selection) {
                guard let selection else { return }
                photoFailed = false
                let photo = await loadPhoto(selection)
                guard !Task.isCancelled else { return }
                if let photo { form.photo = photo }
                photoFailed = photo == nil
                self.selection = nil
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
                    .disabled(form.name.isEmpty || form.outcome == nil || selection != nil)
                }
            }
            .alert("Visit wasn’t saved", isPresented: $saveFailed) {
                Button("OK") {}
            } message: {
                Text("Check available storage and try again. Your entries are still here.")
            }
        }
    }

    private nonisolated func loadPhoto(_ item: PhotosPickerItem) async -> Data? {
        guard let data = try? await item.loadTransferable(type: Data.self), !Task.isCancelled else {
            return nil
        }
        return ShopPhoto.jpeg(from: data)
    }
}
