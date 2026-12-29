import DesignSystem
import Domain
import SwiftUI

/// A pet's page reads like its paper booklet.
struct PetView: View {
    let id: UUID
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var form: PetForm?
    @State private var isArchiving = false
    @State private var isDeleting = false
    @State private var saveFailed = false
    /// The sky is still behind the clock and the buttons, and not yet scrolled away.
    @State private var isBehindBars = true

    var body: some View {
        ScrollView {
            if let pet = app.records.pets[id] {
                // The page comes up over the park like a sheet of paper.
                VStack(spacing: -PetHeader.overlap) {
                    PetHeader(pet: pet)
                        .onGeometryChange(for: Bool.self) { $0.frame(in: .global).maxY > PetHeader.overlap + PetHeader.bars } action: { isBehindBars = $0 }
                    page(pet).page().background(Color.ground, in: .rect(topLeadingRadius: Radius.xl, topTrailingRadius: Radius.xl))
                }
            }
        }
        .background(Color.ground)
        .inlineTitle()
        .topBar(looks: bars)
        .alert("Could not save. Nothing was changed.", isPresented: $saveFailed) {}
    }

    /// For the buttons. The clock follows too, except after a list that was scrolled: then the phone keeps its colour until this page is scrolled.
    private var bars: ColorScheme? {
        guard isBehindBars, let pet = app.records.pets[id], pet.archived == nil else { return nil }
        return pet.tint.color.bars
    }

    private func page(_ pet: Pet) -> some View {
        // An archived pet's page can be read, not changed.
        let isHere = pet.archived == nil
        return VStack(alignment: .leading, spacing: Space.s4) {
            if let archived = pet.archived {
                Text("Archived on \(archived.long). No reminders. Everything you recorded is still here.").card()
            }
            AllergyCards(pet: pet, edit: isHere ? { form = .allergy($0, of: pet, app: app) } : nil)
            PetFacts(pet: pet)
            // Something never given to an archived pet will not be given any more.
            let items = app.records.treatments(of: id).filter { isHere || !app.records.doses(of: $0.id).isEmpty }
            if items.isEmpty { Text("No vaccine recorded yet").foregroundStyle(Color.textQuiet) }
            ForEach(items) { ItemSection(item: $0, pet: pet) { form = .smallPrint(of: $0, app: app) } }
            if let licence = app.records.licence(of: id) { LicenceSection(item: licence, pet: pet) }
            BookletSection(pet: pet).padding(.top, Space.s4)
            PetVets(pet: pet).padding(.top, Space.s4)
            NotesSection(pet: pet, add: { form = .note(of: pet, app: app) }, edit: isHere ? { form = .note($0, of: pet, app: app) } : nil).padding(.top, Space.s4)
            DetailsCard(pet: pet).padding(.top, Space.s4)
            if isHere { additions(pet).padding(.top, Space.s4) }
            actions(pet).padding(.top, isHere ? 0 : Space.s4)
        }
        .toolbar { if isHere { ToolbarItem(placement: .primaryAction) { Button("Edit") { form = .details(of: pet, app: app) } } } }
        .sheet(item: $form) { PetFormSheet(form: $0).holdsTheScreen().environment(app).tint(.ink).foregroundStyle(Color.text) }
    }

    private func additions(_ pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Add to \(pet.name)’s page").font(.cardTitle).accessibilityAddTraits(.isHeader)
            Button("Add a sticker", systemImage: "plus") { app.addSticker(for: pet) }.buttonStyle(.wide(.second))
            AddToPage(pet: pet) { form = $0 }
        }
    }

    @ViewBuilder private func actions(_ pet: Pet) -> some View {
        VStack(spacing: Space.s2) {
            if pet.archived == nil {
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
                let doses = app.records.treatments(of: id).reduce(0) { $0 + app.records.doses(of: $1.id).count }, photos = app.records.booklet(of: id).count, weights = app.records.weights(of: id).count
                let allergies = app.records.allergies(of: id).count, notes = app.records.notes(of: id).count
                Text(verbatim: [doses == 0 ? nil : doses == 1 ? String(spoken: "This also deletes 1 dose.") : String(spoken: "This also deletes \(doses) doses."),
                                photos == 0 ? nil : photos == 1 ? String(spoken: "1 booklet photo is deleted too.") : String(spoken: "\(photos) booklet photos are deleted too."),
                                weights == 0 ? nil : weights == 1 ? String(spoken: "1 weight is deleted too.") : String(spoken: "\(weights) weights are deleted too."),
                                allergies == 0 ? nil : allergies == 1 ? String(spoken: "1 allergy is deleted too.") : String(spoken: "\(allergies) allergies are deleted too."),
                                notes == 0 ? nil : notes == 1 ? String(spoken: "1 note is deleted too.") : String(spoken: "\(notes) notes are deleted too."),
                                app.records.licence(of: id) == nil ? nil : String(spoken: "The city licence is deleted too."),
                                String(spoken: "It cannot be undone.")].compactMap(\.self).joined(separator: " "))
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
