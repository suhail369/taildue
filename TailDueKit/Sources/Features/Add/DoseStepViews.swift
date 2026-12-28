import DesignSystem
import Domain
import SwiftUI

struct StickerStepView: View {
    let model: AddModel
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        StepPage(model: model, question: question, help: isFirst ? Text("Look for the newest sticker or date in the paper booklet.") : nil, action: Text("Next")) {
            if !textSize.isAccessibilitySize { StickerPreview(model: model) }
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
                LabelledField("Name on the sticker", text: Binding { model.state.itemName } set: { model.send(.itemName($0)) })
            }
            GivenField(model: model).padding(.top, Space.s2)
        }
    }

    /// The newest sticker is enough to start. After that the owner may add anything, also an older one.
    private var isFirst: Bool { model.app.records.items(of: model.state.petID).isEmpty }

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
                NextDayPicker(model: model, day: due) { model.send(.when(.notYet(due: $0))) }
                if model.isMissed {
                    PassedNote(model: model)
                } else {
                    (due.map { Text($0.long) } ?? Text("Tap the date the vet gave you.")).font(.detail).foregroundStyle(Color.textQuiet)
                }
            }
        } else {
            StepPage(model: model, question: Text("What next date did the vet write?"), action: Text("Record as given")) {
                StickerPreview(model: model)
                NextField(model: model)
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
        StepPage(model: model, question: Text("New dose for \(model.state.name)"), action: Text("Record as given")) {
            StickerPreview(model: model)
            GivenField(model: model, allowsNotYet: false)
            Text("What next date did the vet write?").font(.rowTitle).accessibilityAddTraits(.isHeader).padding(.top, Space.s3).id(Self.nextQuestion)
            NextField(model: model)
        }
    }
}
