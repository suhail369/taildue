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
                tint: Binding { model.state.tint } set: { model.send(.tint($0)) }
            )
        }
    }
}

/// Name, kind and colour. Also used to change them later.
struct PetFields: View {
    @Binding var name: String
    @Binding var kind: Pet.Kind?
    @Binding var tint: Pet.Tint
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3)) : AnyLayout(HStackLayout(spacing: Space.s3))
        VStack(alignment: .leading, spacing: Space.s6) {
            layout {
                PetBadge(name: name, color: tint.color, isLarge: true)
                LabelledField("Name", text: $name)
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Kind of animal").font(.rowTitle).accessibilityAddTraits(.isHeader)
                ChipRows {
                    ForEach(Pet.Kind.allCases, id: \.self) { choice in
                        Button(choice.name) { kind = choice }
                            .buttonStyle(.chip(isOn: kind == choice))
                            .accessibilityAddTraits(kind == choice ? .isSelected : [])
                    }
                }
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Colour").font(.rowTitle).accessibilityAddTraits(.isHeader)
                ChipRows { ForEach(Pet.Tint.allCases, id: \.self, content: swatch) }
            }
        }
    }

    private func swatch(_ choice: Pet.Tint) -> some View {
        Button { tint = choice } label: {
            Circle().fill(choice.color)
                .overlay { Circle().strokeBorder(tint == choice ? Color.ink : .lineStrong, lineWidth: tint == choice ? 3 : 1.5) }
                .overlay { if tint == choice { Image(systemName: "checkmark").font(.rowTitle).foregroundStyle(Color.text) } }
                .frame(width: 48, height: 48)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.name)
        .accessibilityAddTraits(tint == choice ? .isSelected : [])
    }
}
