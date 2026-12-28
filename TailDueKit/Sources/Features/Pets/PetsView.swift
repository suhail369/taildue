import DesignSystem
import Domain
import SwiftUI

struct PetsView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let pets = app.records.pets.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let here = pets.filter { $0.archived == nil }, archived = pets.filter { $0.archived != nil }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ForEach(here) { PetRow(pet: $0) }
                    Button("Add a pet", systemImage: "plus") { app.addPet() }.buttonStyle(.wide(.quiet))
                    if !archived.isEmpty {
                        Text("Archived pets").font(.cardTitle).accessibilityAddTraits(.isHeader)
                        Text("No reminders for these pets. Their records stay here.").font(.detail).foregroundStyle(Color.textQuiet)
                        ForEach(archived) { PetRow(pet: $0) }
                    }
                }
                .page()
            }
            .background(Color.ground)
            .navigationTitle("Pets")
            .navigationDestination(for: UUID.self) { PetView(id: $0) }
        }
    }
}

/// Pets are in the order of their names, so each one is always in the same place. What is urgent is on the Due tab.
private struct PetRow: View {
    let pet: Pet
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationLink(value: pet.id) {
            Labelled(badge: PetBadge(name: pet.name, color: pet.archived == nil ? pet.tint.color : .panel)) {
                Text(verbatim: pet.name).font(.rowTitle)
                if let archived = pet.archived {
                    Text("Archived \(archived.short)").font(.detail).foregroundStyle(Color.textQuiet)
                } else if let entry = app.list.next(for: pet.id) {
                    if entry.state == .later, let next = entry.next {
                        Text("\(entry.item.title), \(next.short)").font(.detail).foregroundStyle(Color.textQuiet)
                    } else {
                        Text(verbatim: entry.item.title).font(.detail).foregroundStyle(Color.textQuiet)
                        entry.state.tag
                    }
                } else {
                    Text("No vaccine recorded yet").font(.detail).foregroundStyle(Color.textQuiet)
                }
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}
