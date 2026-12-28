import DesignSystem
import Domain
import SwiftUI

struct StickerStepView: View {
    let model: AddModel

    var body: some View {
        StepPage(model: model, question: question, action: Text("Next")) {
            ChipRows {
                ForEach(AddMachine.ItemChoice.allCases, id: \.self) { choice in
                    let isOn = model.state.choice == choice
                    Button(name(of: choice)) { model.send(.choose(choice)) }
                        .buttonStyle(.chip(isOn: isOn))
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            if model.state.choice == .typed {
                LabelledField("Name on the sticker", text: Binding { model.state.itemName } set: { model.send(.itemName($0)) })
            }
            GivenField(model: model).padding(.top, Space.s3)
        }
    }

    private var question: Text {
        let hasRecords = model.state.pet.map { !model.app.records.items(of: $0.id).isEmpty } ?? false
        return hasRecords ? Text("What is the next sticker in \(model.state.name)’s booklet?") : Text("What is the newest sticker in \(model.state.name)’s booklet?")
    }

    private func name(of choice: AddMachine.ItemChoice) -> LocalizedStringKey {
        switch choice {
        case .rabies: "Rabies"
        case .deworming: "Deworming"
        case .tickAndFlea: "Tick and flea"
        case .typed: "Type the name"
        }
    }
}

struct NextStepView: View {
    let model: AddModel

    var body: some View {
        if case .notYet(let due) = model.state.dose.when {
            StepPage(model: model, question: Text("When did the vet say to come?"), action: Text("Save")) {
                if let item = model.state.item { Text("\(item.title) for \(model.state.name)").foregroundStyle(Color.textQuiet) }
                DayWheel(day: due, start: model.app.today, range: Day(1980, 1, 1)...Day(2100, 1, 1), zone: model.app.clock.timeZone()) { model.send(.when(.notYet(due: $0))) }
                (due.map { Text($0.long) } ?? Text("Turn the wheel to the date the vet gave you.")).font(.detail).foregroundStyle(Color.textQuiet)
            }
        } else {
            StepPage(model: model, question: Text("What next date did the vet write?"), action: Text("Record as given")) {
                NextField(model: model)
            }
        }
    }
}

/// "Record as given" on something already in the list. Nothing is recorded until the owner taps the button.
struct RecordStepView: View {
    let model: AddModel

    var body: some View {
        StepPage(model: model, question: Text(verbatim: model.state.item?.title ?? ""), action: Text("Record as given")) {
            Text(verbatim: model.state.name).foregroundStyle(Color.textQuiet)
            GivenField(model: model, allowsNotYet: false)
            Text("What next date did the vet write?").font(.rowTitle).accessibilityAddTraits(.isHeader).padding(.top, Space.s3)
            NextField(model: model)
        }
    }
}
