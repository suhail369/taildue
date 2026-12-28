import DesignSystem
import Domain
import SwiftUI

struct DueView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s3) {
                    BackupTroubleCard()
                    if app.remindersAreMissing { RemindersOffCard() }
                    ForEach(app.openVisits) { OpenVisitCard(visit: $0) }
                    if app.list.entries.isEmpty && app.list.waiting.isEmpty { NothingDue() }
                    ForEach(app.list.entries) { entry in
                        let isFirst = entry.id == app.list.entries.first?.id
                        if isFirst && entry.isUrgent { DueCard(entry: entry) }
                        // What is on the card of the trip is not listed a second time.
                        else if isFirst || app.trip?.entries.contains(entry) != true { DueRow(entry: entry) }
                        if isFirst, let trip = app.trip { TripCard(trip: trip) }
                    }
                    ForEach(app.list.waiting) { WaitingCard(pet: $0) }
                    ForEach(app.list.undated.filter { !app.list.waiting.contains($0.pet) }) { UndatedRow(undated: $0) }
                    if app.backup.shouldOffer { BackupOfferCard() }
                }
                .page()
            }
            .background(Color.ground)
            .navigationTitle("Due")
            .navigationDestination(for: OpenPhoto.self) { PhotoView(start: $0) }
            .toolbar { ToolbarItem(placement: .primaryAction) { AddMenu() } }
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

private struct DueRow: View {
    let entry: DueEntry
    @Environment(AppModel.self) private var app

    /// Nothing can be booked or recorded sensibly before the vet has said when.
    private var needsDate: Bool { entry.state == .noDate && entry.unanswered == nil }

    var body: some View {
        Button { needsDate ? app.setDate(of: entry.item, for: entry.pet) : app.openVisit(for: entry) } label: {
            Labelled(badge: PetFace(entry.pet)) {
                Text(verbatim: entry.item.title).font(.rowTitle)
                if entry.isBooked, let next = entry.next { Text("\(entry.pet.name), due \(next.long)").font(.detail).foregroundStyle(Color.textQuiet) }
                else { Text(verbatim: entry.pet.name).font(.detail).foregroundStyle(Color.textQuiet) }
                if entry.state == .later, entry.unanswered == nil, let next = entry.next { StatusTag(Text(next.long), icon: "calendar", tone: .plain) } else { DueTags(entry: entry) }
            }
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityHint(needsDate ? Text("Adds the next date") : Text("Shows what you can do"))
    }
}

private struct WaitingCard: View {
    let pet: Pet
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
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Label("Reminders are off", systemImage: "bell.slash").font(.rowTitle)
                Text("This list still works, but the phone will not tell you when something is due.").font(.detail).foregroundStyle(Color.textQuiet)
            }
            if app.permission == .notAsked {
                Button("Turn on reminders") { Task { await app.answerOffer(turnOn: true) } }.buttonStyle(.wide(.second))
            } else {
                // The phone asks only once. After a no, only its own Settings can change it.
                Button("Open Settings") { if let url = PhoneSettings.notifications { openURL(url) } }.buttonStyle(.wide(.second))
            }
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
