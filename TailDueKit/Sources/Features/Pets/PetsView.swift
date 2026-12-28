import DesignSystem
import Domain
import SwiftUI

struct PetsView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let pets = app.records.petsByName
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
                    BackupRow().padding(.top, Space.s4)
                }
                .page()
            }
            .background(Color.ground)
            .navigationTitle("Pets")
            .navigationDestination(for: UUID.self) { PetView(id: $0) }
            .navigationDestination(for: OpenPhoto.self) { PhotoView(start: $0) }
            .navigationDestination(for: OpenWeights.self) { WeightView(id: $0.pet) }
            .navigationDestination(for: OpenVet.self) { VetView(id: $0.id) }
            .navigationDestination(for: OpenCard.self) { CardView(id: $0.pet) }
        }
    }
}

/// Pets are in the order of their names, so each one is always in the same place. What is urgent is on the Due tab.
private struct PetRow: View {
    let pet: Pet
    @Environment(AppModel.self) private var app

    var body: some View {
        Beside {
            NavigationLink(value: pet.id) { summary.contentShape(.rect) }.buttonStyle(.plain)
            if pet.archived == nil { CardChip(pet: pet) }
        }
        .card()
    }

    private var summary: some View {
        Labelled(badge: PetFace(pet)) {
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
    }
}

/// Until there is a Settings screen, this is where backup lives.
private struct BackupRow: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let copies = app.backup.copies
        Button { app.backup.page = .overview } label: {
            Labelled(badge: SymbolBadge("folder.fill", color: .ink, fill: .inkSoft)) {
                Text("Backup").font(.rowTitle)
                if copies.folder == nil {
                    Text("Your records are only on this phone").font(.detail).foregroundStyle(Color.textQuiet)
                } else if copies.trouble != nil, !copies.isSaving {
                    StatusTag(Text("The last copy was not saved"), icon: "exclamationmark.circle", tone: .overdue)
                } else {
                    copies.status.font(.detail).foregroundStyle(Color.textQuiet)
                }
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}
