import DesignSystem
import Domain
import SwiftUI

struct VisitPetsStep: View {
    let model: VisitModel

    var body: some View {
        let pets = model.state.order.compactMap { model.app.records.pets[$0] }
        VisitPage(model: model, question: pets.count == 1 ? Text("A visit with \(pets[0].name)") : Text("Which pets were seen?"), action: Text("Next")) {
            // With one pet there is nothing to choose.
            if pets.count > 1 {
                VStack(spacing: Space.s2) {
                    ForEach(pets) { pet in
                        TickRow(isOn: model.state.pets.contains(pet.id)) { model.send(.pet(pet.id)) } label: {
                            Labelled(badge: PetFace(pet)) {
                                Text(verbatim: pet.name).font(.rowTitle)
                                DueLines(entries: model.app.list.entries.filter { $0.pet.id == pet.id && $0.isUrgent })
                            }
                        }
                    }
                }
            }
            VisitDayAndVet(model: model).padding(.top, Space.s2)
        }
    }
}

/// Why this pet is ticked. Only the most urgent thing, because the next question lists everything.
private struct DueLines: View {
    let entries: [DueEntry]

    var body: some View {
        if let first = entries.first {
            Text(verbatim: first.item.title).font(.detail).foregroundStyle(Color.textQuiet)
            DueTags(entry: first)
            if entries.count == 2 { Text("1 more is due too.").font(.detail).foregroundStyle(Color.textQuiet) }
            if entries.count > 2 { Text("\(entries.count - 1) more are due too.").font(.detail).foregroundStyle(Color.textQuiet) }
        } else {
            Text("Nothing due soon").font(.detail).foregroundStyle(Color.textQuiet)
        }
    }
}

struct VisitGivenStep: View {
    let model: VisitModel

    var body: some View {
        let pets = model.pets
        VisitPage(model: model, question: pets.count == 1 ? Text("What did \(pets[0].name) get?") : Text("What did each pet get?"), help: Text("Choose everything that was given."), action: Text("Next")) {
            ForEach(pets) { GivenCard(model: model, pet: $0) }
        }
    }
}

private struct GivenCard: View {
    let model: VisitModel
    let pet: Pet
    @FocusState private var isTyping: Bool
    @State private var isChoosingPhoto = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Labelled(badge: PetFace(pet)) { Text(verbatim: pet.name).font(.rowTitle).accessibilityAddTraits(.isHeader) }
            ChipRows {
                ForEach(VisitMachine.treatments(for: pet.id, in: model.state, model.app.records), id: \.self) { treatment in
                    let isOn = model.state.has(treatment, pet.id)
                    Button { model.send(.treatment(treatment, pet: pet.id)) } label: { Text(verbatim: treatment.title) }
                        .buttonStyle(.chip(isOn: isOn))
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                }
                Button("Type a name", systemImage: "pencil.line") {
                    isTyping = !isOpen
                    model.send(isOpen ? .addTyped(pet: pet.id) : .typing("", pet: pet.id))
                }
                .buttonStyle(.chip())
            }
            if isOpen {
                LabelledField("Name on the sticker", text: Binding { model.state.typing[pet.id] ?? "" } set: { if isOpen { model.send(.typing($0, pet: pet.id)) } })
                    .focused($isTyping)
                    .onSubmit { model.send(.addTyped(pet: pet.id)) }
                    .onAppear { isTyping = true }
            }
            photo
        }
        .card()
    }

    private var isOpen: Bool { model.state.typing[pet.id] != nil }

    @ViewBuilder private var photo: some View {
        AdderNote(state: model.adder(for: pet.id).state)
        if !model.adder(for: pet.id).state.isAdding {
            Button { isChoosingPhoto = true } label: {
                HStack(spacing: Space.s3) {
                    if let page = model.state.photos[pet.id] {
                        SmallPage(id: page).frame(width: 45, height: 60)
                        Text("Change photo")
                    } else {
                        Label("Add a photo of the page", systemImage: "photo.badge.plus")
                    }
                }
                .font(.detail.weight(.semibold))
                .foregroundStyle(Color.ink)
                .frame(minHeight: Space.target)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .photoChoice(isOpen: $isChoosingPhoto, for: pet.id, current: model.state.photos[pet.id], adder: model.adder(for: pet.id)) { model.send(.photo($0, pet: pet.id)) }
        }
    }
}

struct VisitNextStep: View {
    let model: VisitModel

    var body: some View {
        VisitPage(model: model, question: Text("What next dates did the vet write?"), help: Text("Check each date against the booklet."), action: model.recordWords) { VisitDates(model: model) }
    }
}

/// After several ticks on a reminder: what was given is known, so everything else fits on one page.
struct VisitRecordStep: View {
    let model: VisitModel

    var body: some View {
        VisitPage(model: model, question: Text("Record what was given"), action: model.recordWords) {
            VisitDayAndVet(model: model)
            Text("What next dates did the vet write?").font(.rowTitle).accessibilityAddTraits(.isHeader).padding(.top, Space.s3).id(model.app.records.vets.isEmpty ? VisitDayAndVet.next : "")
            VisitDates(model: model)
        }
    }
}

private extension VisitModel {
    var recordWords: Text { doses.count == 1 ? Text("Record 1 dose") : Text("Record \(doses.count) doses") }
}
