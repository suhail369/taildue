import DesignSystem
import Domain
import SwiftUI

/// "Which vet gave it?" The usual vet is filled in only for today. Without any vet there is no question.
struct GiverField: View {
    var question = Text("Which vet gave it?")
    let vets: [Vet]
    let chosen: UUID?
    let choose: (DoseDraft.Giver) -> Void

    var body: some View {
        if !vets.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                question.font(.rowTitle).accessibilityAddTraits(.isHeader)
                ChipRows {
                    ForEach(vets) { vet in
                        let isOn = vet.id == chosen
                        Button { choose(isOn ? .nobodyNoted : .vet(vet.id)) } label: { Text(verbatim: vet.title) }
                            .buttonStyle(.chip(isOn: isOn))
                            .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
                if chosen == nil { Text("Leave it open if you gave it at home.").font(.detail).foregroundStyle(Color.textQuiet) }
            }
        }
    }
}
