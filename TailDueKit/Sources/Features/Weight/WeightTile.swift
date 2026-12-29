import DesignSystem
import Domain
import SwiftUI

struct OpenWeights: Hashable { let pet: UUID }

/// The newest weight on a pet's page, and the way to all of them. Without weights it says so, except on an archived pet's page.
struct WeightTile: View {
    let pet: Pet
    @Environment(AppModel.self) private var app

    var body: some View {
        let last = app.records.weights(of: pet.id).last
        NavigationLink(value: OpenWeights(pet: pet.id)) {
            FactTile("scalemass.fill", value: last.map { Text(verbatim: app.unit.text($0.grams)) } ?? Text("Weight"), label: last == nil ? Text("No weights yet") : Text("Weight"), fill: .tileGreen)
        }
        .accessibilityLabel(Text("Weight"))
        .accessibilityValue(last.map { Text(verbatim: "\(app.unit.text($0.grams)), \($0.day.long)") } ?? Text("No weights yet"))
    }
}
