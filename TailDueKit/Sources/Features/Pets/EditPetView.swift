import DesignSystem
import Domain
import SwiftUI

struct EditPetView: View {
    let pet: Pet
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var kind: Pet.Kind?
    @State private var tint: Pet.Tint
    @State private var failed = false

    init(pet: Pet) {
        self.pet = pet
        _name = State(initialValue: pet.name)
        _kind = State(initialValue: pet.kind)
        _tint = State(initialValue: pet.tint)
    }

    var body: some View {
        let hasName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        NavigationStack {
            ScrollView { PetFields(name: $name, kind: $kind, tint: $tint).page() }
                .background(Color.ground)
                .navigationTitle("Details")
                .inlineTitle()
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
                .bottomBar {
                    if failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) }
                    Button(hasName ? "Save details" : "Type a name first", action: save).buttonStyle(.wide()).disabled(!hasName)
                }
        }
        .foregroundStyle(Color.text)
    }

    private func save() {
        var changed = pet
        changed.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        changed.kind = kind ?? pet.kind
        changed.tint = tint
        Task {
            do {
                try await app.save([.savePet(changed)])
                dismiss()
            } catch { failed = true }
        }
    }
}
