import DesignSystem
import Domain
import SwiftUI

struct EditPetView: View {
    let pet: Pet
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var kind: Pet.Kind?
    @State private var tint: PetTint
    @State private var photo: PhotoDraft
    @State private var failed = false

    init(pet: Pet) {
        self.pet = pet
        _name = State(initialValue: pet.name)
        _kind = State(initialValue: pet.kind)
        _tint = State(initialValue: pet.tint)
        _photo = State(initialValue: PhotoDraft(pet.photo))
    }

    var body: some View {
        let hasName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        NavigationStack {
            ScrollView { PetFields(name: $name, kind: $kind, tint: $tint, photo: photo) { photo.handle($0) }.page() }
                .background(Color.ground)
                .navigationTitle("Details")
                .inlineTitle()
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
                .bottomBar {
                    if failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) }
                    Button(!hasName ? "Type a name first" : photo.isAdding ? "Adding the photo" : "Save details", action: save)
                        .buttonStyle(.wide())
                        .disabled(!hasName || photo.isAdding)
                }
        }
        .foregroundStyle(Color.text)
    }

    private func save() {
        var changed = pet
        changed.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        changed.kind = kind ?? pet.kind
        changed.tint = tint
        changed.photo = photo.photo
        Task {
            do {
                try await app.save([.savePet(changed)])
                dismiss()
            } catch { failed = true }
        }
    }
}
