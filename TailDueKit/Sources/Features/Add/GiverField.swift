import DesignSystem
import Domain
import SwiftUI

/// "Which vet gave it?" The usual vet is filled in only for a dose given today. Without any vet there is no question.
struct GiverField: View {
    let model: AddModel

    var body: some View {
        let app = model.app, vets = app.records.pets[model.state.petID].map { pet in app.records.vetsByName.filter { pet.vets.contains($0.id) } } ?? []
        if model.state.dose.given != nil, !vets.isEmpty {
            let chosen = AddMachine.vet(model.state, today: app.today, records: app.records)?.id
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Which vet gave it?").font(.rowTitle).accessibilityAddTraits(.isHeader)
                ChipRows {
                    ForEach(vets) { vet in
                        let isOn = vet.id == chosen
                        Button { model.send(.giver(isOn ? .nobodyNoted : .vet(vet.id))) } label: { Text(verbatim: vet.title) }
                            .buttonStyle(.chip(isOn: isOn))
                            .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
                if chosen == nil { Text("Leave it open if you gave it at home.").font(.detail).foregroundStyle(Color.textQuiet) }
            }
        }
    }
}
