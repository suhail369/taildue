import DesignSystem
import Domain
import SwiftUI

/// Our five colours, and at the end any other one.
struct ColorField: View {
    @Binding var tint: PetTint
    @Environment(\.self) private var environment

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Colour").font(.rowTitle).accessibilityAddTraits(.isHeader)
            ChipRows {
                ForEach(PetTint.ready, id: \.self) { choice in
                    Button { tint = choice } label: { Swatch(choice.color.fill, isOn: tint == choice) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(choice.name)
                        .accessibilityAddTraits(tint == choice ? .isSelected : [])
                }
                OwnSwatch(color: Binding { tint.color.fill } set: { mix($0) }, markColor: tint.color.text, isOn: isOwn)
                    .accessibilityLabel(Text("Own colour"))
                    .accessibilityAddTraits(isOwn ? .isSelected : [])
            }
        }
    }

    private var isOwn: Bool { if case .own = tint { true } else { false } }

    private func mix(_ color: Color) {
        let parts = color.resolve(in: environment)
        tint = .own(.mixed(red: Double(parts.red), green: Double(parts.green), blue: Double(parts.blue)))
    }
}
