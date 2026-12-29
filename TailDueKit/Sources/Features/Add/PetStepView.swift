import DesignSystem
import Domain
import SwiftUI

struct PetStepView: View {
    let model: AddModel
    @Environment(\.dynamicTypeSize) private var textSize
    @FocusState private var isNaming: Bool

    var body: some View {
        StepPage(model: model, question: Text("Who is the booklet for?"), action: Text("Next"), pet: .sitting, typing: isNaming ? PetFields.namePlace : nil) {
            PetFields(
                name: Binding { model.state.name } set: { model.send(.name($0)) },
                kind: Binding { model.state.kind } set: { if let kind = $0 { model.send(.kind(kind)) } },
                tint: Binding { model.state.tint } set: { model.send(.tint($0)) },
                photo: model.state.photo,
                hasPicture: textSize.isAccessibilitySize,
                isNaming: $isNaming
            ) { model.send(.photo($0)) }
        }
    }
}
