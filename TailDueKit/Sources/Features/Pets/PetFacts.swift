import DesignSystem
import Domain
import SwiftUI

/// The weight, the usual vet and the vaccination card, each one tap away. What a pet does not have yet has no tile.
struct PetFacts: View {
    let pet: Pet
    @Environment(AppModel.self) private var app

    var body: some View {
        let vet = app.records.usualVet(of: pet), hasCard = VaccineCard(of: pet, in: app.records, on: app.today) != nil, hasWeights = pet.archived == nil || !app.records.weights(of: pet.id).isEmpty
        // Without any of them an empty row would still take up room.
        if hasWeights || vet != nil || hasCard {
            FactRow {
                if hasWeights { WeightTile(pet: pet) }
                if let vet {
                    NavigationLink(value: OpenVet(id: vet.id)) { FactTile("stethoscope", value: Text(verbatim: vet.title), label: Text("Vet"), fill: .tileYellow) }
                        .accessibilityLabel(Text("Usual vet"))
                        .accessibilityValue(Text(verbatim: vet.title))
                }
                if hasCard {
                    NavigationLink(value: OpenCard(pet: pet.id)) { FactTile("doc.text.fill", value: Text("Card"), label: Text("To share"), fill: .tilePink) }
                        .accessibilityLabel(Text("Vaccination card for \(pet.name)"))
                }
            }
            .buttonStyle(.plain)
        }
    }
}
