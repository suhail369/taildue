import DesignSystem
import Domain
import SwiftUI

struct OpenWeights: Hashable { let pet: UUID }

/// The newest weight on a pet's page, and the way to all of them.
struct WeightRow: View {
    let pet: Pet
    @Environment(AppModel.self) private var app

    var body: some View {
        let weights = app.records.weights(of: pet.id)
        // Nothing can be added to an archived pet, so without weights there is nothing to open.
        if pet.archived == nil || !weights.isEmpty {
            let words = words(weights)
            NavigationLink(value: OpenWeights(pet: pet.id)) {
                Opening {
                    Labelled(badge: SymbolBadge("scalemass.fill", color: .ink, fill: .inkSoft)) {
                        Text(verbatim: words.title).font(.rowTitle)
                        Text(verbatim: words.detail).font(.detail).foregroundStyle(Color.textQuiet)
                    }
                }
                .card()
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Weight"))
            .accessibilityValue(Text(verbatim: weights.isEmpty ? words.detail : "\(words.title), \(words.detail)"))
            .accessibilityAddTraits(.isButton)
        }
    }

    private func words(_ all: [Weight]) -> (title: String, detail: String) {
        guard let last = all.last else { return (String(localized: "Weight"), String(localized: "No weights yet")) }
        let unit = WeightUnit.ofThisPhone, shown = WeightSpan.shortest(for: all, today: app.today).weights(in: all, today: app.today)
        // The same change as the graph opens with.
        let detail = if shown.count > 1 { unit.change(from: shown[0], to: last, today: app.today) } else { last.day.long }
        return (unit.text(last.grams), detail)
    }
}
