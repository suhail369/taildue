import DesignSystem
import Domain
import SwiftUI

/// The batch number and the product name of a dose that is recorded already. The photo of its sticker stays in view, because that is where they are read.
struct SmallPrintForm: View {
    @Bindable var model: FormModel<Dose>
    @FocusState private var isTyping: Bool

    var body: some View {
        let item = model.app.records.items[model.draft.itemID], pet = item.flatMap { model.app.records.pets[$0.petID] }
        // Which dose it is, and not what the fields are called: with the photo and the keyboard there is little room.
        FormSheet(model: model, title: Text("\(item?.title ?? "") for \(pet?.name ?? "")"), action: Text("Save"), page: model.draft.photo) {
            Text("Given \(model.draft.given.long)").foregroundStyle(Color.textQuiet)
            SmallPrintFields(print: $model.draft.smallPrint, isFocused: $isTyping)
        }
        .onAppear { if model.draft.smallPrint.isEmpty { isTyping = true } }
    }
}
