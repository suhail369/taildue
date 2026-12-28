import DesignSystem
import Domain
import SwiftUI

/// The usual vet on a pet's page, and any other one that sees it.
struct PetVets: View {
    let pet: Pet
    @Environment(AppModel.self) private var app
    @State private var form: VetModel?

    var body: some View {
        let usual = app.records.usualVet(of: pet), others = app.records.vetsByName.filter { pet.vets.contains($0.id) && $0.id != pet.usualVet }
        // An archived pet that never had a vet shows nothing, and an empty list would still take up room.
        if pet.archived == nil || usual != nil || !others.isEmpty { VStack(alignment: .leading, spacing: Space.s3) {
            if usual != nil || pet.archived == nil {
                Beside {
                    Text("Usual vet").font(.cardTitle).accessibilityAddTraits(.isHeader).frame(maxWidth: .infinity, alignment: .leading)
                    if usual != nil, pet.archived == nil { Button("Change", action: choose).buttonStyle(.chip()).accessibilityLabel(Text("Change the usual vet")) }
                }
                if let usual { row(usual) } else {
                    Text("With a usual vet, a reminder can call them in one tap.").font(.detail).foregroundStyle(Color.textQuiet)
                    Button(app.records.vets.isEmpty ? "Add your vet" : "Choose the usual vet", action: choose).buttonStyle(.wide(.second))
                }
            }
            if !others.isEmpty {
                (others.count == 1 ? Text("Other vet") : Text("Other vets")).font(.cardTitle).accessibilityAddTraits(.isHeader).padding(.top, Space.s2)
                ForEach(others) { row($0) }
            }
        }
        .vetSheet($form) }
    }

    private func choose() { form = VetModel(VetMachine.new(id: app.clock.newID(), for: pet), app: app) }

    private func row(_ vet: Vet) -> some View {
        Beside {
            NavigationLink(value: OpenVet(id: vet.id)) { VetLabel(vet: vet).contentShape(.rect) }.buttonStyle(.plain)
            if pet.archived == nil { CallChip(vet: vet) }
        }
        .card()
    }
}
