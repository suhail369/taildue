import DesignSystem
import Domain
import SwiftUI

/// What is known about the pet itself. Only what was filled in.
struct DetailsCard: View {
    let pet: Pet
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if pet.hasDetails {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Details").font(.cardTitle).accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: Space.s3) {
                    if !pet.breed.isEmpty { row("Breed", pet.breed) }
                    if let sex = pet.sex { row("Sex", sex == .female ? String(spoken: "Female") : String(spoken: "Male")) }
                    if let birth = pet.birth { row("Born", birth.words) }
                    // A vet or a shelter asks for this number, so it can be copied.
                    if !pet.chip.isEmpty { row("Microchip", pet.chip).textSelection(.enabled) }
                }
                .card()
            }
        }
    }

    private func row(_ title: LocalizedStringKey, _ value: String) -> some View {
        let isBelow = textSize.isAccessibilitySize
        return Beside {
            // The value gets all the room that is left, so a chip number stays on one line.
            Text(title).foregroundStyle(Color.textQuiet).layoutPriority(1)
            Text(verbatim: value).multilineTextAlignment(isBelow ? .leading : .trailing).frame(maxWidth: .infinity, alignment: isBelow ? .leading : .trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// What this pet's page does not have yet. An empty section for each of them would push the booklet out of sight.
struct AddToPage: View {
    let pet: Pet
    let open: (PetForm) -> Void
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            row(app.records.allergies(of: pet.id).isEmpty ? "An allergy" : "Another allergy") { open(.allergy(of: pet, app: app)) }
            if app.records.notes(of: pet.id).isEmpty {
                Divider().overlay(Color.line)
                row("A note") { open(.note(of: pet, app: app)) }
            }
            // For every kind of animal, because the app knows no city's rules.
            if app.records.licence(of: pet.id) == nil {
                Divider().overlay(Color.line)
                row("A city licence") { app.renewLicence(of: pet) }
            }
            if !pet.hasDetails {
                Divider().overlay(Color.line)
                row("Breed, birthday and more") { open(.details(of: pet, app: app)) }
            }
        }
        .rowsCard()
    }

    private func row(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                Text(title).font(.rowTitle).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "plus").font(.rowTitle).foregroundStyle(Color.ink).accessibilityHidden(true)
            }
            .padding(.vertical, Space.s2)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

private extension Pet { var hasDetails: Bool { !breed.isEmpty || sex != nil || birth != nil || !chip.isEmpty } }
