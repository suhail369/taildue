import DesignSystem
import Domain
import SwiftUI

/// A pet's page reads like its paper booklet.
struct PetView: View {
    let id: UUID
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false
    @State private var isArchiving = false
    @State private var isDeleting = false
    @State private var saveFailed = false

    var body: some View {
        ScrollView {
            if let pet = app.records.pets[id] { page(pet).page() }
        }
        .background(Color.ground)
        .inlineTitle()
        .alert("Could not save. Nothing was changed.", isPresented: $saveFailed) {}
    }

    private func page(_ pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Labelled(badge: PetFace(pet, size: .large)) {
                Text(verbatim: pet.name).font(.screenTitle).accessibilityAddTraits(.isHeader)
                Text(pet.kind.name).font(.detail).foregroundStyle(Color.textQuiet)
            }
            if let archived = pet.archived {
                Text("Archived on \(archived.long). No reminders. Everything you recorded is still here.").card()
            }
            WeightRow(pet: pet)
            // Something never given to an archived pet will not be given any more.
            let items = app.records.items(of: id).filter { pet.archived == nil || !app.records.doses(of: $0.id).isEmpty }
            if items.isEmpty { Text("No vaccine recorded yet").foregroundStyle(Color.textQuiet) }
            ForEach(items) { ItemSection(item: $0, pet: pet) }
            BookletSection(pet: pet).padding(.top, Space.s4)
            PetVets(pet: pet).padding(.top, Space.s4)
            actions(pet).padding(.top, Space.s4)
        }
        .toolbar { if pet.archived == nil { ToolbarItem(placement: .primaryAction) { Button("Edit") { isEditing = true } } } }
        .sheet(isPresented: $isEditing) { EditPetView(pet: pet).holdsTheScreen().environment(app).tint(.ink) }
    }

    @ViewBuilder private func actions(_ pet: Pet) -> some View {
        VStack(spacing: Space.s2) {
            if pet.archived == nil {
                Button("Add a sticker", systemImage: "plus") { app.addSticker(for: pet) }.buttonStyle(.wide(.second))
                archiveButton(pet)
            } else {
                Button("Bring \(pet.name) back") { save(pet, archived: nil) }.buttonStyle(.wide(.second))
            }
            deleteButton(pet)
        }
    }

    // Each question belongs to its own button, because iOS shows it next to the view that asks it.
    private func archiveButton(_ pet: Pet) -> some View {
        Button("Archive \(pet.name)") { isArchiving = true }.buttonStyle(.wide(.quiet))
            .confirmationDialog("Archive \(pet.name)?", isPresented: $isArchiving, titleVisibility: .visible) {
                Button("Archive \(pet.name)") { save(pet, archived: app.today) }
            } message: {
                Text("For a pet that has died or lives somewhere else now. Reminders stop at once. The records stay, and you can bring \(pet.name) back.")
            }
    }

    private func deleteButton(_ pet: Pet) -> some View {
        Button("Delete \(pet.name)") { isDeleting = true }.buttonStyle(.wide(.quiet))
            .confirmationDialog("Delete \(pet.name)?", isPresented: $isDeleting, titleVisibility: .visible) {
                Button("Delete \(pet.name)", role: .destructive) { change([.deletePet(id)], then: { dismiss() }) }
            } message: {
                let doses = app.records.items(of: id).reduce(0) { $0 + app.records.doses(of: $1.id).count }, photos = app.records.booklet(of: id).count, weights = app.records.weights(of: id).count
                Text(verbatim: [doses == 0 ? nil : doses == 1 ? String(localized: "This also deletes 1 dose.") : String(localized: "This also deletes \(doses) doses."),
                                photos == 0 ? nil : photos == 1 ? String(localized: "1 booklet photo is deleted too.") : String(localized: "\(photos) booklet photos are deleted too."),
                                weights == 0 ? nil : weights == 1 ? String(localized: "1 weight is deleted too.") : String(localized: "\(weights) weights are deleted too."),
                                String(localized: "It cannot be undone.")].compactMap(\.self).joined(separator: " "))
            }
    }

    private func save(_ pet: Pet, archived: Day?) {
        var changed = pet
        changed.archived = archived
        change([.savePet(changed)])
    }

    private func change(_ changes: [Records.Change], then done: @escaping () -> Void = {}) {
        Task {
            do {
                try await app.save(changes)
                done()
            } catch { saveFailed = true }
        }
    }
}
