import DesignSystem
import Domain
import SwiftUI

struct DueView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s3) {
                    if !app.list.pets.isEmpty { DueStage(pets: app.list.pets, holdsCard: holdsCard) }
                    BackupTroubleCard()
                    if app.remindersAreMissing { RemindersOffCard() }
                    ForEach(app.openVisits) { OpenVisitCard(visit: $0) }
                    if app.list.pets.isEmpty { NothingDue() }
                    if let first { DueCard(entry: first, isHeld: holdsCard) }
                    if let trip = app.trip { TripCard(trip: trip) }
                    ForEach(rows.filter(\.isLate)) { DueRow(entry: $0) }
                    ForEach(app.list.waiting) { pet in WaitingCard(pet: pet, isHeld: holdsCard && first == nil && pet == app.list.waiting.first) }
                    group("Coming up", rows.filter { !$0.isLate && $0.state != .noDate })
                    group("Without a date", rows.filter { !$0.isLate && $0.state == .noDate })
                    ForEach(app.list.undated.filter { !app.list.waiting.contains($0.pet) }) { UndatedRow(undated: $0) }
                    if app.backup.shouldOffer { BackupOfferCard() }
                }
                .page()
                .background(alignment: .top) { if !app.list.pets.isEmpty { DuePark() } }
            }
            .background(Color.ground)
            .pageTitle("Due")
            .navigationDestination(for: OpenPhoto.self) { PhotoView(start: $0) }
            .toolbar { ToolbarItem(placement: .primaryAction) { AddMenu() } }
        }
    }

    /// What is due next has a card of its own, but only when it is soon.
    private var first: DueEntry? { app.list.entries.first.flatMap { $0.isUrgent ? $0 : nil } }

    /// What is on the card of the trip is not listed a second time.
    private var rows: [DueEntry] { app.list.entries.filter { $0.id != first?.id && app.trip?.entries.contains($0) != true } }

    /// When something else has to be read first, the pet does not draw attention to a card further down.
    private var holdsCard: Bool { (first != nil || !app.list.waiting.isEmpty) && !app.backup.hasTrouble && !app.remindersAreMissing && app.openVisits.isEmpty }

    @ViewBuilder private func group(_ title: LocalizedStringKey, _ entries: [DueEntry]) -> some View {
        if !entries.isEmpty {
            Text(title).font(.cardTitle).accessibilityAddTraits(.isHeader).padding(.top, Space.s3)
            ForEach(entries) { DueRow(entry: $0) }
        }
    }
}

/// Names the pet for every sticker, so one pet never gets another one's vaccine.
struct AddMenu: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Menu("Add", systemImage: "plus") {
            Button("Record a visit", systemImage: "stethoscope") { app.startVisit() }
            ForEach(app.records.pets.values.filter { $0.archived == nil }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }) { pet in
                Button("Sticker for \(pet.label)") { app.addSticker(for: pet) }
            }
            Button("New pet", systemImage: "pawprint") { app.addPet() }
        }
    }
}

private struct WaitingCard: View {
    let pet: Pet
    let isHeld: Bool
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Labelled(badge: PetFace(pet)) {
                Text(verbatim: pet.name).font(.rowTitle)
                if let undated = app.list.undated.first(where: { $0.id == pet.id }) {
                    undated.count.font(.detail).foregroundStyle(Color.textQuiet)
                    Text("No dates added yet").font(.detail).foregroundStyle(Color.textQuiet)
                } else {
                    Text("No vaccine recorded yet").font(.detail).foregroundStyle(Color.textQuiet)
                }
            }
            Button(app.drafts[pet.id] == nil ? "Add the newest sticker" : "Continue") { app.addSticker(for: pet) }.buttonStyle(.wide())
        }
        .card()
        .held(by: isHeld ? pet : nil)
    }
}

/// What only stands on a photo gets no reminder, and the owner should not think that it does.
private struct UndatedRow: View {
    let undated: UndatedPhotos

    var body: some View {
        NavigationLink(value: OpenPhoto(photo: undated.photos[0].id)) {
            Labelled(badge: PetFace(undated.pet)) {
                undated.count.font(.rowTitle)
                Text(verbatim: undated.pet.name).font(.detail).foregroundStyle(Color.textQuiet)
                StatusTag(Text("No dates added yet"), icon: "photo", tone: .plain)
            }
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Opens the photo"))
    }
}

private extension UndatedPhotos {
    var count: Text { photos.count == 1 ? Text("1 booklet photo") : Text("\(photos.count) booklet photos") }
}

private struct RemindersOffCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Label("Reminders are off", systemImage: "bell.slash").font(.rowTitle)
                Text("This list still works, but the phone will not tell you when something is due.").font(.detail).foregroundStyle(Color.textQuiet)
            }
            TurnOnReminders()
        }
        .card()
    }
}

/// Only when every pet is archived.
private struct NothingDue: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Nothing due").font(.cardTitle)
            Text("Archived pets have no reminders. Add a pet to start a new booklet.").foregroundStyle(Color.textQuiet)
        }
        .card()
    }
}
