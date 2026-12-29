import DesignSystem
import Domain
import SwiftUI

struct PetsView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        // In the order of their names, so each one is always in the same place. What is urgent is on the Due tab.
        let pets = app.records.petsByName.filter { $0.archived == nil }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ForEach(pets) { PetCard(pet: $0) }
                    if pets.isEmpty { Button("Add a pet", systemImage: "plus") { app.addPet() }.buttonStyle(.wide()) }
                    if pets.count < app.records.pets.count {
                        NavigationLink(value: OpenArchived()) {
                            Opening { Labelled(badge: SymbolBadge("archivebox.fill", on: .petSlate)) { Text("Archived pets").font(.rowTitle) } }.card()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .page()
            }
            .background(Color.ground)
            .pageTitle("Pets")
            .toolbar { ToolbarItem(placement: .primaryAction) { Button("Add a pet", systemImage: "plus") { app.addPet() } } }
            .navigationDestination(for: UUID.self) { PetView(id: $0) }
            .navigationDestination(for: OpenArchived.self) { _ in ArchivedPetsView() }
            .navigationDestination(for: OpenPhoto.self) { PhotoView(start: $0) }
            .navigationDestination(for: OpenWeights.self) { WeightView(id: $0.pet) }
            .navigationDestination(for: OpenVet.self) { VetView(id: $0.id) }
            .navigationDestination(for: OpenCard.self) { CardView(id: $0.pet) }
        }
    }
}

private struct PetCard: View {
    let pet: Pet
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationLink(value: pet.id) {
            ParkCard(picture: app.photos.picture(of: pet), color: pet.tint.color) {
                Text(verbatim: pet.name).font(.cardTitle)
                Group { if let age = pet.birth?.age(on: app.today) { Text("\(Text(pet.kind.name)), \(age.words)") } else { Text(pet.kind.name) } }.font(.detail.weight(.medium))
            } need: {
                app.list.next(for: pet.id)?.tagWithTitle ?? StatusTag(Text("No vaccine recorded yet"), icon: "syringe", tone: .plain)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

private struct OpenArchived: Hashable {}

/// Quiet and apart, so that nobody comes across a pet that has died while looking for another one.
private struct ArchivedPetsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let pets = app.records.petsByName.filter { $0.archived != nil }
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Archived pets").font(.screenTitle).accessibilityAddTraits(.isHeader)
                    Text("No reminders for these pets. Their records stay here.").foregroundStyle(Color.textQuiet)
                }
                ForEach(pets) { pet in
                    NavigationLink(value: pet.id) {
                        Opening {
                            Labelled(badge: PetFace(pet)) {
                                Text(verbatim: pet.name).font(.rowTitle)
                                if let archived = pet.archived { Text("Archived \(archived.short)").font(.detail).foregroundStyle(Color.textQuiet) }
                            }
                        }
                        .card()
                    }
                    .buttonStyle(.plain)
                }
            }
            .page()
        }
        .background(Color.ground)
        .inlineTitle()
        // The last one was deleted or brought back on its own page. Whoever is still there stays there.
        .onAppear { if pets.isEmpty { dismiss() } }
    }
}
