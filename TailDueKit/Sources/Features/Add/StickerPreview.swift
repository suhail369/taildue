import DesignSystem
import Domain
import SwiftUI

/// The sticker as it will be in the booklet. It fills in while the owner answers, so it is always clear what is being recorded, and for whom.
/// A photo of the real one takes its place.
struct StickerPreview: View {
    let model: AddModel
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let state = model.state
        if !textSize.isAccessibilitySize, state.page == nil {
            DoseSticker(title: item.map { .filled($0.title) } ?? .blank, detail: Text(verbatim: state.name), symbol: item?.symbol, color: state.tint.color,
                        nextDue: next.map { .filled(Text($0.short)) } ?? .blank, mark: state.dose.isNotYet ? .notYet : .toStamp(state.dose.given.map { Text($0.short) }), batch: batch) {
                PetFace(kind: state.kind, photo: state.photo.photo, color: .ready(.surface))
            }
            .animation(.snappy, value: state)
            // An empty stamp would be read out as "Given". The questions around it already say what is known.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.map { Text("\($0.title) for \(Text(verbatim: state.name))") } ?? Text(verbatim: state.name))
        } else if let item {
            // With very large text or a photo above it the sticker would fill the screen, so only its words are left.
            Text("\(item.title) for \(Text(verbatim: state.name))").font(.rowTitle)
        }
    }

    /// The line for it is there as soon as the owner wants to type it. If it came with the first letter, the field would jump away under the finger.
    private var batch: StickerText {
        guard model.state.dose.given != nil, let print = model.state.dose.smallPrint else { return .none }
        return print.batchText.map { .filled($0) } ?? .blank
    }

    private var next: Day? { model.state.dose.nextDue }

    private var item: (title: Text, symbol: String)? {
        if let item = model.state.item { return (Text(verbatim: item.title), item.symbol) }
        guard let choice = model.state.choice else { return nil }
        if choice != .typed { return (Text(choice.name), choice.symbol) }
        return model.state.itemName.isEmpty ? nil : (Text(verbatim: model.state.itemName), "syringe.fill")
    }
}

extension AddMachine.ItemChoice {
    var name: LocalizedStringKey {
        switch self {
        case .rabies: "Rabies"
        case .deworming: "Deworming"
        case .tickAndFlea: "Tick and flea"
        case .typed: "Type the name"
        }
    }

    var symbol: String {
        switch self {
        case .rabies: "syringe.fill"
        case .deworming: "pills.fill"
        case .tickAndFlea: "ladybug.fill"
        case .typed: "pencil.line"
        }
    }
}
