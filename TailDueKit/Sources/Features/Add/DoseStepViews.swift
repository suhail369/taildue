import DesignSystem
import Domain
import SwiftUI

struct StickerStepView: View {
    private static let namePlace = "name on the sticker"

    let model: AddModel
    @Environment(\.dynamicTypeSize) private var textSize
    @FocusState private var isNaming: Bool

    var body: some View {
        StepPage(model: model, question: question, help: help, action: Text("Next"), typing: isNaming ? Self.namePlace : nil) {
            if model.state.page == nil, !model.pages.state.isAdding { offer }
            if !textSize.isAccessibilitySize, model.state.page == nil { StickerPreview(model: model) }
            TileGrid(narrowest: 150) {
                ForEach(AddMachine.ItemChoice.allCases, id: \.self) { choice in
                    let isOn = model.state.choice == choice
                    Button { model.send(.choose(choice)) } label: {
                        HStack(spacing: Space.s2) {
                            Image(systemName: choice.symbol).font(.title3).frame(minWidth: 28).accessibilityHidden(true)
                            Text(choice.name)
                        }
                        .padding(.horizontal, Space.s1)
                    }
                    .buttonStyle(.tile(isOn: isOn, alignment: .leading))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            if model.state.choice == .typed {
                LabelledField("Name on the sticker", text: Binding { model.state.itemName } set: { model.send(.itemName($0)) }, isFocused: $isNaming).id(Self.namePlace)
            }
            GivenField(when: model.state.dose.when) { model.send(.when($0)) }.padding(.top, Space.s2)
            DoseGiver(model: model).padding(.top, Space.s2)
            DoseSmallPrint(model: model).padding(.top, Space.s2)
        }
    }

    private var help: Text? {
        if !model.pages.state.added.isEmpty { return Text("Saved in the booklet. You can add the dates now or later.") }
        return isFirst ? Text("Look for the newest sticker or date in the paper booklet.") : nil
    }

    private var offer: some View {
        let isEmpty = model.app.records.booklet(of: model.state.petID).isEmpty
        return PhotoOffer(title: isEmpty ? Text("Add photos of the booklet") : Text("Use a booklet photo"),
                          detail: isEmpty ? Text("Type from the photo now, or add the dates later.") : Text("It stays in view while you type.")) { model.isChoosingPhoto = true }
            .photoChoice(for: model)
    }

    /// The newest sticker is enough to start. After that the owner may add anything, also an older one.
    private var isFirst: Bool { model.app.records.treatments(of: model.state.petID).isEmpty }

    private var question: Text {
        isFirst ? Text("What was \(model.state.name)’s last vaccine or treatment?") : Text("What do you want to add for \(model.state.name)?")
    }
}

struct NextStepView: View {
    let model: AddModel

    var body: some View {
        if case .notYet(let due) = model.state.dose.when {
            StepPage(model: model, question: Text("When did the vet say to come?"), action: Text("Save")) {
                StickerPreview(model: model)
                NextDayPicker(dose: model.state.dose, newest: model.newest) { model.send(.when(.notYet(due: $0))) }
                if model.isMissed, let due {
                    PassedNote(next: due, pet: model.state.name)
                } else {
                    (due.map { Text($0.long) } ?? Text("Tap the date the vet gave you.")).font(.detail).foregroundStyle(Color.textQuiet)
                }
            }
        } else {
            StepPage(model: model, question: Text("What next date did the vet write?"), action: Text("Record as given"), symbol: "checkmark.seal.fill") {
                StickerPreview(model: model)
                NextField(dose: model.state.dose, newest: model.newest, pet: model.state.name) { model.send(.next($0)) }
            }
        }
    }
}

/// "Record as given" on something already in the list. Nothing is recorded until the owner taps the button.
struct RecordStepView: View {
    /// So the page can scroll to it.
    static let nextQuestion = "next question"
    let model: AddModel

    var body: some View {
        StepPage(model: model, question: Text("New dose for \(model.state.name)"), action: Text("Record as given"), symbol: "checkmark.seal.fill") {
            StickerPreview(model: model)
            if model.state.page == nil, !model.pages.state.isAdding { PhotoOffer(title: Text("Add a photo of the sticker"), detail: nil) { model.isChoosingPhoto = true }.photoChoice(for: model) }
            GivenField(when: model.state.dose.when, allowsNotYet: false) { model.send(.when($0)) }
            DoseGiver(model: model).padding(.top, Space.s3)
            DoseSmallPrint(model: model).padding(.top, Space.s3)
            Text("What next date did the vet write?").font(.rowTitle).accessibilityAddTraits(.isHeader).padding(.top, Space.s3).id(Self.nextQuestion)
            NextField(dose: model.state.dose, newest: model.newest, pet: model.state.name) { model.send(.next($0)) }
        }
    }
}

/// Only the vets of this pet, and only for something that was given.
private struct DoseGiver: View {
    let model: AddModel

    var body: some View {
        if model.state.dose.given != nil, let pet = model.app.records.pets[model.state.petID] {
            GiverField(vets: model.app.records.vetsByName.filter { pet.vets.contains($0.id) }, chosen: AddMachine.vet(model.state, today: model.app.today, records: model.app.records)?.id) { model.send(.giver($0)) }
        }
    }
}

/// Only for something that was given: a sticker that is not pasted in yet has no number.
private struct DoseSmallPrint: View {
    let model: AddModel

    var body: some View {
        if model.state.dose.given != nil { SmallPrintField(print: Binding { model.state.dose.smallPrint } set: { if let print = $0 { model.send(.smallPrint(print)) } }) }
    }
}
