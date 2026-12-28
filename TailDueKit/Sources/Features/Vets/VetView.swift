import DesignSystem
import Domain
import SwiftUI

/// One vet or clinic: how to reach them, and which pets they see.
struct VetView: View {
    let id: UUID
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var form: VetModel?
    @State private var isRemoving = false
    @State private var isPicking = false
    @State private var saveFailed = false

    var body: some View {
        ScrollView {
            if let vet = app.records.vets[id] { page(vet).page() }
        }
        .background(Color.ground)
        .inlineTitle()
        .vetSheet($form)
        // The same vet can be open under Pets and under Vets, and a restored backup may not have it.
        .onChange(of: app.records.vets[id] == nil) { _, isGone in if isGone { dismiss() } }
        .alert("Could not save. Nothing was changed.", isPresented: $saveFailed) {}
    }

    private func page(_ vet: Vet) -> some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: vet.title).font(.screenTitle).accessibilityAddTraits(.isHeader)
                if let place = vet.place { Text(verbatim: place).foregroundStyle(Color.textQuiet) }
            }
            ReachVet(vet: vet)
            if vet.call == nil {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text("No phone number yet, so reminders cannot offer a call.")
                    Button("Add a number") { edit(vet) }.buttonStyle(.wide(.second))
                }
                .card()
            }
            VetDetails(vet: vet)
            pets(vet).padding(.top, Space.s4)
            VStack(alignment: .leading, spacing: Space.s3) {
                if let copied = vet.copied {
                    Text("Copied from Contacts on \(copied.long). Changes you make there do not reach TailDue.").font(.detail).foregroundStyle(Color.textQuiet)
                    Button("Replace from Contacts") { isPicking = true }.buttonStyle(.wide(.quiet))
                }
                removeButton(vet)
            }
            .padding(.top, Space.s4)
        }
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Edit") { edit(vet) } } }
        .contactPicker(isOpen: $isPicking) { contact in
            let model = VetModel(VetMachine.change(vet, records: app.records), app: app)
            model.send(.contact(contact))
            form = model
        }
    }

    private func edit(_ vet: Vet) { form = VetModel(VetMachine.change(vet, records: app.records), app: app) }

    // MARK: Pets

    private func pets(_ vet: Vet) -> some View {
        let pets = app.records.pets(of: id)
        return VStack(alignment: .leading, spacing: Space.s3) {
            Text("Pets").font(.cardTitle).accessibilityAddTraits(.isHeader)
            if pets.isEmpty {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text("No pet is linked to this vet.")
                    Button("Choose pets") { edit(vet) }.buttonStyle(.wide(.second))
                }
                .card()
            }
            ForEach(pets) { pet in
                Beside {
                    Labelled(badge: PetFace(pet)) {
                        Text(verbatim: pet.name).font(.rowTitle)
                        if pet.usualVet == id { StatusTag(Text("Usual vet"), icon: "checkmark", tone: .plain) }
                    }
                    if pet.usualVet != id {
                        Button("Make usual") { save(app.records.linking(id, to: Set(pets.map(\.id)), usualFor: pet.id), telling: String(localized: "\(vet.title) is now \(pet.name)’s usual vet")) }
                            .buttonStyle(.chip())
                            .fixedSize()
                            .accessibilityLabel(Text("Make \(vet.title) the usual vet of \(pet.name)"))
                    }
                }
                .card()
            }
        }
    }

    // MARK: Removing

    private func removeButton(_ vet: Vet) -> some View {
        Button("Remove vet") { isRemoving = true }.buttonStyle(.wide(.quiet))
            .alert("Remove \(vet.title)?", isPresented: $isRemoving) {
                Button("Remove vet", role: .destructive) { save([.deleteVet(id)], telling: String(localized: "\(vet.title) removed")) }
                Button("Keep \(vet.title)", role: .cancel) {}
            } message: {
                let losing = app.records.pets(of: id).filter { $0.usualVet == id }.map(\.name), keeps = String(localized: "Doses you already recorded keep the name \(vet.title).")
                let names = losing.formatted(.list(type: .and))
                Text(verbatim: losing.isEmpty ? keeps : (losing.count == 1 ? String(localized: "\(names) will have no usual vet until you choose one.") : String(localized: "\(names) will all have no usual vet until you choose one.")) + " " + keeps)
            }
    }

    private func save(_ changes: [Records.Change], telling text: String) {
        Task { do { try await app.save(changes, telling: text) } catch { saveFailed = true } }
    }
}
