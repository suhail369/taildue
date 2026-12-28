import DesignSystem
import Domain
import SwiftUI

struct VetFormView: View {
    let model: VetModel

    private var draft: VetDraft { model.state.draft }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    (model.state.isNew ? Text("New vet") : Text("Vet details")).font(.question).accessibilityAddTraits(.isHeader)
                    (model.state.isFromContacts ? Text("Filled in from Contacts. Check it before you save.") : Text("Only a name or a clinic is needed.")).foregroundStyle(Color.textQuiet)
                }
                LabelledField("Vet’s name", text: text(\.name), kind: .name)
                LabelledField("Clinic", text: text(\.clinic), kind: .name)
                numbers
                addresses
                LabelledField("Email", text: text(\.email), kind: .email)
                LabelledField("Note", text: text(\.note), kind: .long)
                pets
            }
            .page()
        }
        .scrollDismissesKeyboard(.interactively)
        .bottomBar {
            if model.state.work == .failed { Text("Could not save. Nothing was changed.").font(.detail).foregroundStyle(Color.overdue) }
            Button(draft.hasName ? "Save vet" : "Add a name or a clinic") { model.send(.save) }.buttonStyle(.wide()).disabled(!draft.hasName || model.isSaving)
        }
    }

    private func change(_ change: (inout VetDraft) -> Void) {
        var draft = draft
        change(&draft)
        model.send(.edit(draft))
    }

    private func text(_ field: WritableKeyPath<VetDraft, String>) -> Binding<String> {
        Binding { draft[keyPath: field] } set: { new in change { $0[keyPath: field] = new } }
    }

    // MARK: Several of one kind

    /// The number that Call uses comes first and says so as soon as there is another one.
    private var numbers: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(draft.phones.indices, id: \.self) { index in
                let number = Binding { index < draft.phones.count ? draft.phones[index].number : "" } set: { new in if index < draft.phones.count { change { $0.phones[index].number = new } } }
                LabelledField(title(of: index), text: number, kind: .phone, hint: model.state.isFromContacts && !draft.hasNumber ? Text("This contact has no number. Add one now or later.") : nil)
                if index > 0, !draft.phones[index].number.isEmpty {
                    Button("Use this number for Call") { model.send(.mainPhone(index)) }.buttonStyle(.chip())
                }
            }
            if draft.phones.last?.number.isEmpty == false { Button("Add another number", systemImage: "plus") { change { $0.phones.append(Vet.Phone("")) } }.buttonStyle(.chip()) }
        }
    }

    private func title(of index: Int) -> LocalizedStringKey {
        let label = draft.phones[index].label
        if draft.phones.count == 1 { return "Phone" }
        if index == 0 { return label.isEmpty ? "Main number" : "Main number, \(label)" }
        return label.isEmpty ? "Other number" : "Other number, \(label)"
    }

    private var addresses: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(draft.addresses.indices, id: \.self) { index in
                let address = Binding { index < draft.addresses.count ? draft.addresses[index] : "" } set: { new in if index < draft.addresses.count { change { $0.addresses[index] = new } } }
                LabelledField(draft.addresses.count == 1 ? "Address" : index == 0 ? "Main address" : "Other address", text: address, kind: .long)
                if index > 0, !draft.addresses[index].isEmpty {
                    Button("Use this address for Directions") { model.send(.mainAddress(index)) }.buttonStyle(.chip())
                }
            }
        }
    }

    // MARK: Pets

    @ViewBuilder private var pets: some View {
        let records = model.app.records, here = records.petsByName.filter { $0.archived == nil }
        if !here.isEmpty {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Which pets see this vet?").font(.cardTitle).accessibilityAddTraits(.isHeader)
                ForEach(here) { pet in
                    let isOn = model.state.ticked.contains(pet.id)
                    TickRow(isOn: isOn) { model.send(.tick(pet.id)) } label: {
                        Labelled(badge: PetFace(pet)) {
                            Text(verbatim: pet.name).font(.rowTitle)
                            VetLink(model.state.vetID, pet, ticked: isOn, usualFor: model.state.pet, records: records).text.font(.detail).foregroundStyle(Color.textQuiet)
                        }
                    }
                }
            }
            .padding(.top, Space.s2)
        }
    }
}

private extension VetLink {
    var text: Text {
        switch self {
        case .isUsual: Text("Usual vet")
        case .becomesUsual: Text("Becomes the usual vet")
        case .losesUsual: Text("Will have no usual vet")
        case .none: Text("No usual vet yet")
        case .other(let vet, isTicked: true): Text("The usual vet stays \(vet.title)")
        case .other(let vet, isTicked: false): Text("Usual vet: \(vet.title)")
        }
    }
}
