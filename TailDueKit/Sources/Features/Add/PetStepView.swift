import DesignSystem
import Domain
import SwiftUI

struct PetStepView: View {
    let model: AddModel

    var body: some View {
        StepPage(model: model, question: Text("Who is the booklet for?"), action: Text("Next")) {
            PetFields(
                name: Binding { model.state.name } set: { model.send(.name($0)) },
                kind: Binding { model.state.kind } set: { if let kind = $0 { model.send(.kind(kind)) } },
                tint: Binding { model.state.tint } set: { model.send(.tint($0)) },
                photo: model.state.photo
            ) { model.send(.photo($0)) }
        }
    }
}
